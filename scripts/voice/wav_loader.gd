class_name EvaWavLoader
extends RefCounted


static func parse_wav_header(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 44:
		return { "ok": false, "error": "WAV file too small (< 44 bytes)." }

	var riff_id: String = bytes.slice(0, 4).get_string_from_ascii()
	var wave_id: String = bytes.slice(8, 12).get_string_from_ascii()
	if riff_id != "RIFF" or wave_id != "WAVE":
		return { "ok": false, "error": "Invalid RIFF/WAVE header." }

	var has_fmt: bool = false
	var has_data: bool = false
	var audio_format: int = 0
	var channels: int = 0
	var sample_rate: int = 0
	var byte_rate: int = 0
	var block_align: int = 0
	var bits_per_sample: int = 0
	var data_offset: int = 0
	var data_size: int = 0

	var offset: int = 12
	var total: int = bytes.size()
	while offset + 8 <= total:
		var chunk_id: String = bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size: int = bytes.decode_u32(offset + 4)
		var chunk_data_off: int = offset + 8
		if chunk_size < 0 or chunk_data_off + chunk_size > total:
			return {
				"ok": false,
				"error": "Truncated WAV chunk '%s' at offset %d." % [chunk_id, offset],
			}

		if chunk_id == "fmt ":
			if chunk_size < 16:
				return { "ok": false, "error": "WAV 'fmt ' chunk is smaller than 16 bytes." }
			audio_format = bytes.decode_u16(chunk_data_off)
			channels = bytes.decode_u16(chunk_data_off + 2)
			sample_rate = bytes.decode_u32(chunk_data_off + 4)
			byte_rate = bytes.decode_u32(chunk_data_off + 8)
			block_align = bytes.decode_u16(chunk_data_off + 12)
			bits_per_sample = bytes.decode_u16(chunk_data_off + 14)
			has_fmt = true
		elif chunk_id == "data":
			data_offset = chunk_data_off
			data_size = chunk_size
			has_data = true

		var padded_size: int = chunk_size + (chunk_size & 1)
		offset = chunk_data_off + padded_size

	if not has_fmt:
		return { "ok": false, "error": "WAV missing 'fmt ' chunk." }
	if not has_data:
		return { "ok": false, "error": "WAV missing 'data' chunk." }
	if data_size <= 0:
		return { "ok": false, "error": "WAV 'data' chunk is empty." }

	var bytes_per_sample: int = maxi(1, bits_per_sample / 8)
	var denom: float = float(maxi(1, sample_rate * maxi(1, channels) * bytes_per_sample))
	var duration_sec: float = float(data_size) / denom
	return {
		"ok": true,
		"error": "",
		"audio_format": audio_format,
		"channels": channels,
		"sample_rate": sample_rate,
		"byte_rate": byte_rate,
		"block_align": block_align,
		"bits_per_sample": bits_per_sample,
		"data_offset": data_offset,
		"data_size": data_size,
		"duration_sec": duration_sec,
	}


static func load_wav_from_bytes(bytes: PackedByteArray) -> AudioStreamWAV:
	var info: Dictionary = parse_wav_header(bytes)
	if not EvaJsonUtil.get_bool(info, "ok", false):
		return null

	var audio_format: int = EvaJsonUtil.get_int(info, "audio_format", 0)
	var channels: int = EvaJsonUtil.get_int(info, "channels", 0)
	var sample_rate: int = EvaJsonUtil.get_int(info, "sample_rate", 0)
	var bits_per_sample: int = EvaJsonUtil.get_int(info, "bits_per_sample", 0)
	var data_offset: int = EvaJsonUtil.get_int(info, "data_offset", 0)
	var data_size: int = EvaJsonUtil.get_int(info, "data_size", 0)

	if audio_format != 1:
		return null
	if channels != 1 and channels != 2:
		return null
	if bits_per_sample != 8 and bits_per_sample != 16:
		return null
	if sample_rate <= 0:
		return null

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = (
		AudioStreamWAV.FORMAT_16_BITS
		if bits_per_sample == 16
		else AudioStreamWAV.FORMAT_8_BITS
	)
	stream.mix_rate = sample_rate
	stream.stereo = (channels == 2)
	stream.data = bytes.slice(data_offset, data_offset + data_size)
	return stream


static func load_wav_file(path: String) -> AudioStreamWAV:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	return load_wav_from_bytes(bytes)
