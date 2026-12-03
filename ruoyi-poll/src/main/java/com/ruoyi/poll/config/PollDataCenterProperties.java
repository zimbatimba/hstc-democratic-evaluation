package com.ruoyi.poll.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

import com.ruoyi.common.utils.StringUtils;

/**
 * 数据中心 api 对接配置（学校《系统api文档》“数据 api”）。
 * <p>
 * 本期只用于“教师信息”按需同步：默认关闭，未显式开启时不会发起任何外部调用。
 * 详见 docs/db-design/UNIFIED-AUTH-DATA-API-2026-12-03.md。
 */
@Component
@ConfigurationProperties(prefix = "poll.datacenter")
public class PollDataCenterProperties
{
    /** 是否启用数据中心同步（默认关闭，按需打开） */
    private boolean enabled = false;

    /** 数据中心服务地址，如 https://data.example.edu.cn */
    private String baseUrl = "";

    /** 调用数据中心的权限 token（统一认证 api → 权限 token → 数据中心 api） */
    private String token = "";

    /** 教师信息接口路径 */
    private String teacherPath = "/api/v1/teachers";

    /** 连接超时（毫秒） */
    private int connectTimeout = 3000;

    /** 读取超时（毫秒） */
    private int readTimeout = 5000;

    /**
     * 是否具备发起调用的最小配置：开关打开且地址、路径齐全。
     */
    public boolean isReady()
    {
        return enabled && StringUtils.isNotBlank(baseUrl) && StringUtils.isNotBlank(teacherPath);
    }

    public boolean isEnabled()
    {
        return enabled;
    }

    public void setEnabled(boolean enabled)
    {
        this.enabled = enabled;
    }

    public String getBaseUrl()
    {
        return baseUrl;
    }

    public void setBaseUrl(String baseUrl)
    {
        this.baseUrl = baseUrl;
    }

    public String getToken()
    {
        return token;
    }

    public void setToken(String token)
    {
        this.token = token;
    }

    public String getTeacherPath()
    {
        return teacherPath;
    }

    public void setTeacherPath(String teacherPath)
    {
        this.teacherPath = teacherPath;
    }

    public int getConnectTimeout()
    {
        return connectTimeout;
    }

    public void setConnectTimeout(int connectTimeout)
    {
        this.connectTimeout = connectTimeout;
    }

    public int getReadTimeout()
    {
        return readTimeout;
    }

    public void setReadTimeout(int readTimeout)
    {
        this.readTimeout = readTimeout;
    }
}
