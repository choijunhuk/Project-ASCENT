class_name ArtUtil
extends RefCounted
## ArtUtil — art_path(문자열)로부터 Texture2D 를 안전하게 로드한다.
## 경로가 비었거나 파일이 없거나 로드 실패면 null 을 반환한다.
## 아트가 아직 없어도 뷰가 텍스트/색으로 폴백하도록 하는 얇은 배선.

static func load_texture(art_path: String) -> Texture2D:
	if art_path.is_empty():
		return null
	if not ResourceLoader.exists(art_path):
		return null
	var res: Resource = load(art_path)
	return res as Texture2D
