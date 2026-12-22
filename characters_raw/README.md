# File gốc nhân vật (không đưa vào game)

Thư mục có `.gdignore` nên Godot bỏ qua. Mỗi nhân vật:
- Model: Tripo3D (gói miễn phí, CC BY 4.0 — ghi công Tripo) → giảm tam giác → Mixamo auto-rig
- Animation: Mixamo (FBX, Without Skin, 30 FPS)

Gộp animation thành `assets/models/characters/<tên>/<tên>_anims.res`:
tạm chép các FBX vào một thư mục trong project (vd `_animsrc/`), mở Godot để import,
rồi chạy `godot --headless --path . -s _animsrc/build.gd`.
