package com.huaxiazhiyun.platform.gateway.config;

import java.net.URI;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

@Validated
@ConfigurationProperties(prefix = "platform.gateway")
public class PlatformGatewayProperties {

    private boolean authenticationRequired;
    private String authMode = "pass-through";
    private String routeMode = "static";
    private URI pricingCompatUri = URI.create("http://localhost:8080");
    private Sentinel sentinel = new Sentinel();

    public boolean isAuthenticationRequired() {
        return authenticationRequired;
    }

    public void setAuthenticationRequired(boolean authenticationRequired) {
        this.authenticationRequired = authenticationRequired;
    }

    public String getAuthMode() {
        return authMode;
    }

    public void setAuthMode(String authMode) {
        this.authMode = authMode;
    }

    public String getRouteMode() {
        return routeMode;
    }

    public void setRouteMode(String routeMode) {
        this.routeMode = routeMode;
    }

    public URI getPricingCompatUri() {
        return pricingCompatUri;
    }

    public void setPricingCompatUri(URI pricingCompatUri) {
        this.pricingCompatUri = pricingCompatUri;
    }

    public Sentinel getSentinel() {
        return sentinel;
    }

    public void setSentinel(Sentinel sentinel) {
        this.sentinel = sentinel;
    }

    public static class Sentinel {

        private boolean enabled = true;
        private String routeId = "pricing-compat-static";
        private double qps = 2.0D;
        private long intervalSec = 1L;

        public boolean isEnabled() {
            return enabled;
        }

        public void setEnabled(boolean enabled) {
            this.enabled = enabled;
        }

        public String getRouteId() {
            return routeId;
        }

        public void setRouteId(String routeId) {
            this.routeId = routeId;
        }

        public double getQps() {
            return qps;
        }

        public void setQps(double qps) {
            this.qps = qps;
        }

        public long getIntervalSec() {
            return intervalSec;
        }

        public void setIntervalSec(long intervalSec) {
            this.intervalSec = intervalSec;
        }
    }
}
