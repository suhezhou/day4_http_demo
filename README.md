# http_demo

基于 Qt 6 / QML 的城市天气查询示例程序。

## 功能说明

- 支持输入中文城市名查询天气
- 先通过高德地理编码 API 按城市名搜索地点
- 如果存在多个同名地点，界面会弹出候选列表供用户选择
- 选定地点后，使用 Open-Meteo Forecast API 获取天气数据
- 展示当前温度、天气状况、湿度和未来 7 天天气预报
- 支持加载状态、错误提示和 API Key 图形界面配置
- 高德 Key 会通过 `QSettings` 持久化保存，下次启动可直接使用

## 具体演示图片（前两张图片没有更新，但是大差不差）
<img width="701" height="1034" alt="8a2a6cecf113a53b7709a893de2b9d7c" src="https://github.com/user-attachments/assets/bd957e6d-683d-4a09-aa0c-9c5ede0688c7" />
<img width="692" height="972" alt="5b6295b13eb2a8bc603345b8bcc56b3c" src="https://github.com/user-attachments/assets/7ded063b-9c08-44c9-9d60-ea82311b662d" />
<img width="814" height="1187" alt="QQ_1775316426388" src="https://github.com/user-attachments/assets/68a1a13c-db91-4856-bde6-8814930b842d" />
<img width="814" height="1187" alt="QQ_1775316478542" src="https://github.com/user-attachments/assets/0552cb89-f4d5-4884-a3cb-ef87f69e4fff" />
在7天这个区域鼠标滚轮可以下滑，显示第七个天气小卡
## 技术结构

- [main.cpp](D:/Qt_qml_proj/http_demo/main.cpp)：应用入口，设置应用信息并注册 `NetworkManager`
- [networkmanager.h](D:/Qt_qml_proj/http_demo/networkmanager.h)
- [networkmanager.cpp](D:/Qt_qml_proj/http_demo/networkmanager.cpp)：负责地理编码、天气请求、候选地点处理和配置保存
- [Main.qml](D:/Qt_qml_proj/http_demo/Main.qml)：固定尺寸界面，包含查询区、地点选择弹层、Key 配置弹层和天气展示区

## 接口说明

### 1. 高德地理编码 API

用于将用户输入的城市名转换为候选地点和经纬度。

### 2. Open-Meteo Forecast API

用于根据经纬度获取当前天气和未来 7 天天气。

## API Key 配置

程序支持两种读取方式：

1. 优先读取环境变量 `AMAP_API_KEY`
2. 如果环境变量不存在，则读取程序通过界面保存的本地配置

推荐直接在程序界面中点击 `配置 Key` 按钮输入并保存。

## 构建方法

### CMake 配置

```powershell
& "C:\Qt\Tools\CMake_64\bin\cmake.exe" -S . -B build -G "MinGW Makefiles" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_COMPILER="C:/Qt/Tools/mingw1310_64/bin/g++.exe"
```

### 编译

```powershell
& "C:\Qt\Tools\mingw1310_64\bin\mingw32-make.exe" -C build
```

### 运行

```powershell
.\build\apphttp_demo.exe
```

如果你的构建产物在其他目录，请按实际路径启动。

## 使用流程

1. 启动程序
2. 首次使用时在界面中输入高德 API Key 并保存
3. 输入城市名，例如 `长沙`、`南阳`
4. 如果出现多个同名地点，从弹出的候选列表中选择正确地点
5. 查看左侧当前天气和右侧未来 7 天天气预报

## 当前实现要点

- 界面为固定尺寸布局，避免复杂自适应导致重叠
- 地点查询与天气查询放在 `WeatherWorker` 中执行
- 多地点候选选择在 QML 层完成
- Key 使用 `QSettings("http_demo", "http_demo")` 保存

## 已知说明

- 高德地理编码需要有效的 Web Service Key
- 天气数据来自 Open-Meteo，因此天气字段和编码解释遵循 Open-Meteo 规则
- 如果查询结果仍有重名歧义，应以候选选择框中的地点为准

## 思路梳理
 整体思路就是一条“输入城市名 -> 解析地点 -> 查天气 -> 更新界面”的链路，分成 C++ 网络层和 QML 界面层两部分。

  C++ 这边核心在 networkmanager.cpp 和 networkmanager.h。NetworkManager 负责给 QML 暴露接口和状态，比如加载中、错误信
  息、天气结果、候选地点列表。真正的网络请求放在 WeatherWorker 里，并被移动到 QThread，这样查地理编码和查天气时不会阻塞
  UI。现在流程是：先读取高德 Key，再调用高德地理编码 API，用城市名换到候选地点和经纬度；如果只有一个候选就直接继续查天
  气，如果有多个候选就把候选列表发给 QML；用户选中后，再用选中的经纬度请求 Open-Meteo Forecast API，最后把温度、湿度、天
  气描述和 7 天预报整理成 QVariantMap 发回界面。Key 的保存用的是 QSettings，这样界面里配一次，后面就能继续读。

  QML 这边核心在 Main.qml。界面是固定尺寸布局，不再依赖复杂自适应，所以模块位置都比较稳定。上面是搜索区和 Key 配置入口，
  中间是加载/错误提示，下面左侧显示当前天气，右侧显示未来 7 天。为了处理重名地点，QML 还加了一个候选地点弹层：当 C++ 返
  回多个候选时，弹层列出所有可选地点，用户点击“选择”后，再调用 fetchWeatherForLocation() 继续后续天气查询。也就是说，QML
  只负责展示和交互，真正的数据获取和判断都在 C++ 里。

  入口文件 main.cpp 的思路很简单：初始化 Qt 应用，设置应用名和组织名，注册 NetworkManager 给 QML 使用，然后加载主界面。
  这样整个项目结构比较清晰，后面如果你想继续扩展，比如换天气 API、增加空气质量、增加收藏城市，基本都可以沿着这个架构继续
  加。


› 现在已经是多线程了吗


• 是，现在已经是多线程了。

  思路是这样的：

  - networkmanager.cpp 里有一个 WeatherWorker
  - NetworkManager 在构造时创建了 QThread m_workerThread
  - 然后把 m_worker->moveToThread(&m_workerThread)
  - 再通过信号槽把请求从主线程转发到工作线程里执行

  也就是说：

  - QML 和界面逻辑在主线程
  - 地理编码请求、天气请求在 WeatherWorker 所在的工作线程
  - 请求完成后，再通过信号把结果发回主线程更新界面

  所以 UI 不会因为网络请求被卡住。
  不过要注意一点：现在的实现虽然在工作线程里，但 WeatherWorker 内部还是用了同步等待的方式去等网络响应。只是因为这个同步
  等待发生在工作线程，所以不会卡界面。换句话说，它是“放到子线程里同步执行”，而不是“主线程里完全异步执行”。这对当前项目已
  经够用了。
