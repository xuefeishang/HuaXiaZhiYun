# Nacos 配置中心分层资产

本目录用于 Phase 1 验证配置中心能力。第一性原理约束如下：

| 问题 | 回答 |
| --- | --- |
| 底层问题 | 规则可配置、业务可扩展、回滚可控 |
| 真实样本 | 旧价格系统兼容窗口配置与后续 pricing 适配开关 |
| 平台能力 | Nacos Config 按 common/platform/module/environment 分层 |
| 验收与回滚 | 通过脚本导入、API 读回；可按 dataId/group/namespace 删除或回滚 Nacos 历史版本 |

## 分层约定

环境使用 Nacos namespace 表达，配置层级使用 group 表达。

| Namespace | 用途 |
| --- | --- |
| `huaxia-dev` | 本地/开发环境配置 |
| `huaxia-prod-template` | 生产模板配置，只放非敏感占位符，不直接作为生产密钥源 |

| Group | 层级 | 用途 |
| --- | --- | --- |
| `COMMON` | common | 所有服务共享的基础配置 |
| `PLATFORM` | platform | 平台基础设施、统一 API、审计、事件等配置 |
| `MODULE` | module | 业务模块或兼容模块配置 |
| `ENVIRONMENT` | environment | 环境差异配置 |

## 导入

先确保 `deploy/docker-compose/platform-infra.yml` 中的 Nacos 已启动。

```powershell
cd E:\ClaudeCodeProject\HuaXiaZhiYun
.\deploy\nacos\import-nacos-configs.ps1 -AdminUser nacos -AdminPassword <your-password>
```

如果是全新 Nacos 且默认管理员尚未初始化，先执行：

```powershell
.\deploy\nacos\import-nacos-configs.ps1 -InitAdmin -IdentityKey huaxia_nacos_identity -IdentityValue <identity-value> -AdminUser nacos -AdminPassword <your-password>
```

脚本不会把密码写入配置文件；密码只通过命令参数或交互输入进入本次请求。

## 验收

脚本完成后应满足：

- namespace `huaxia-dev` 与 `huaxia-prod-template` 存在。
- `huaxia-dev` 中四层配置可按 `dataId + group + namespace` 读回。
- 配置内容不包含数据库、Redis、RabbitMQ、MinIO、Nacos 的真实密码。
- `pricing-compat.yaml` 只表达兼容窗口和开关，不承载新平台能力。

## 服务发现烟测

在真实 Gateway 服务骨架建立前，可先用 Nacos Naming API 验证注册发现底座：

```powershell
.\deploy\nacos\register-discovery-smoke.ps1 -AdminUser nacos -AdminPassword <your-password>
```

验收点：

- `platform-gateway-smoke` 注册到 `huaxia-dev` namespace、`PLATFORM` group。
- 查询实例列表能读回 `127.0.0.1:18080` 且 `healthy=true`。
- 该烟测只验证基础设施，不代表真实 Gateway 服务已完成。

清理烟测实例：

```powershell
.\deploy\nacos\register-discovery-smoke.ps1 -AdminUser nacos -AdminPassword <your-password> -Deregister
```

## 回滚

优先使用 Nacos 控制台的历史版本回滚单个配置。

如果要删除本目录导入的开发配置，可执行：

```powershell
.\deploy\nacos\import-nacos-configs.ps1 -AdminUser nacos -AdminPassword <your-password> -Delete
```

删除动作只删除 manifest 中声明的配置项，不删除 namespace。
