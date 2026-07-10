package com.huaxiazhiyun.platform.gateway.config;

import com.alibaba.csp.sentinel.adapter.gateway.common.SentinelGatewayConstants;
import com.alibaba.csp.sentinel.adapter.gateway.common.rule.GatewayFlowRule;
import com.alibaba.csp.sentinel.adapter.gateway.common.rule.GatewayRuleManager;
import com.alibaba.csp.sentinel.slots.block.RuleConstant;
import jakarta.annotation.PostConstruct;
import java.util.Set;
import org.springframework.context.annotation.Configuration;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;

@Configuration(proxyBeanMethods = false)
@ConditionalOnProperty(prefix = "platform.gateway.sentinel", name = "enabled", havingValue = "true", matchIfMissing = true)
public class SentinelGatewayRateLimitConfiguration {

    private final PlatformGatewayProperties properties;

    public SentinelGatewayRateLimitConfiguration(PlatformGatewayProperties properties) {
        this.properties = properties;
    }

    @PostConstruct
    void loadGatewayFlowRules() {
        PlatformGatewayProperties.Sentinel sentinel = properties.getSentinel();
        GatewayFlowRule pricingCompatRule = new GatewayFlowRule(sentinel.getRouteId())
                .setResourceMode(SentinelGatewayConstants.RESOURCE_MODE_ROUTE_ID)
                .setGrade(RuleConstant.FLOW_GRADE_QPS)
                .setCount(sentinel.getQps())
                .setIntervalSec(sentinel.getIntervalSec())
                .setControlBehavior(RuleConstant.CONTROL_BEHAVIOR_DEFAULT);

        GatewayRuleManager.loadRules(Set.of(pricingCompatRule));
    }
}
