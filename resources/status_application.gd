class_name StatusApplication
extends Resource
## StatusApplication — 카드/효과가 부여할 상태이상 1건의 정의.

enum ApplyTarget { CARD_TARGET, SELF }

@export var status_id: StringName = &""
@export var stacks: int = 1
@export var apply_target: ApplyTarget = ApplyTarget.CARD_TARGET
