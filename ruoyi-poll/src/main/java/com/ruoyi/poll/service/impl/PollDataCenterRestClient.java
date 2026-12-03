package com.ruoyi.poll.service.impl;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.config.PollDataCenterProperties;
import com.ruoyi.poll.domain.PollTeacherInfo;
import com.ruoyi.poll.service.IPollDataCenterClient;

/**
 * 数据中心 api 的 HTTP 实现（JDK HttpClient，避免额外依赖）。
 * <p>
 * 骨架说明：鉴权按“静态 Bearer token”实现（文档：统一认证 api → 权限 token → 数据中心 api）。
 * 若实际需要先换取短时 token，在这里补一步换取即可；字段别名集中在 {@link #toTeacher} 调整。
 */
@Component
public class PollDataCenterRestClient implements IPollDataCenterClient
{
    private static final Logger log = LoggerFactory.getLogger(PollDataCenterRestClient.class);

    /** 响应包装里可能出现的数组字段名 */
    private static final String[] ARRAY_KEYS = { "data", "rows", "list", "result", "records" };

    @Autowired
    private PollDataCenterProperties properties;

    @Override
    public List<PollTeacherInfo> fetchTeachers()
    {
        if (!properties.isReady())
        {
            throw new ServiceException("数据中心同步未启用或未配置（poll.datacenter.enabled / base-url）");
        }

        String url = joinUrl(properties.getBaseUrl(), properties.getTeacherPath());
        HttpRequest.Builder builder = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofMillis(properties.getReadTimeout()))
                .header("Accept", "application/json")
                .GET();
        if (StringUtils.isNotBlank(properties.getToken()))
        {
            builder.header("Authorization", "Bearer " + properties.getToken());
        }

        HttpClient client = HttpClient.newBuilder()
                .connectTimeout(Duration.ofMillis(properties.getConnectTimeout()))
                .build();

        HttpResponse<String> response;
        try
        {
            response = client.send(builder.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
        }
        catch (InterruptedException e)
        {
            Thread.currentThread().interrupt();
            throw new ServiceException("调用数据中心教师接口被中断");
        }
        catch (Exception e)
        {
            log.warn("调用数据中心教师接口失败：{} {}", url, e.getMessage());
            throw new ServiceException("调用数据中心教师接口失败：" + e.getMessage());
        }

        if (response.statusCode() != 200)
        {
            log.warn("数据中心教师接口返回 HTTP {}，url={}", response.statusCode(), url);
            throw new ServiceException("数据中心教师接口返回 HTTP " + response.statusCode());
        }
        return parse(response.body());
    }

    /**
     * 解析响应：兼容 {"code":200,"data":[...]}、{"rows":[...]} 与裸数组。
     */
    List<PollTeacherInfo> parse(String body)
    {
        if (StringUtils.isBlank(body))
        {
            return Collections.emptyList();
        }

        Object parsed;
        try
        {
            parsed = JSON.parse(body);
        }
        catch (Exception e)
        {
            throw new ServiceException("数据中心教师接口返回非 JSON 内容");
        }

        JSONArray array;
        if (parsed instanceof JSONArray jsonArray)
        {
            array = jsonArray;
        }
        else if (parsed instanceof JSONObject jsonObject)
        {
            Object code = jsonObject.get("code");
            if (code != null && !"200".equals(String.valueOf(code)) && !"0".equals(String.valueOf(code)))
            {
                throw new ServiceException("数据中心教师接口返回失败：" + jsonObject.getString("msg"));
            }
            array = findArray(jsonObject, 0);
        }
        else
        {
            array = null;
        }

        if (array == null)
        {
            throw new ServiceException("数据中心教师接口返回结构无法识别（期望数组或 data/rows 数组）");
        }

        List<PollTeacherInfo> list = new ArrayList<>(array.size());
        for (int i = 0; i < array.size(); i++)
        {
            Object element = array.get(i);
            if (element instanceof JSONObject item)
            {
                list.add(toTeacher(item));
            }
        }
        return list;
    }

    private JSONArray findArray(JSONObject object, int depth)
    {
        for (String key : ARRAY_KEYS)
        {
            Object value = object.get(key);
            if (value instanceof JSONArray jsonArray)
            {
                return jsonArray;
            }
            if (value instanceof JSONObject nested && depth < 2)
            {
                JSONArray found = findArray(nested, depth + 1);
                if (found != null)
                {
                    return found;
                }
            }
        }
        return null;
    }

    private PollTeacherInfo toTeacher(JSONObject item)
    {
        PollTeacherInfo info = new PollTeacherInfo();
        info.setGh(text(item, "gh", "teacherNo", "teacher_no", "jobNo", "jobNumber"));
        info.setXm(text(item, "xm", "name", "teacherName", "realName"));
        info.setSzdw(text(item, "szdw", "unit", "deptName", "department", "orgName"));
        info.setStatus(normalizeStatus(text(item, "status", "state", "workStatus")));
        return info;
    }

    private String text(JSONObject item, String... keys)
    {
        for (String key : keys)
        {
            Object value = item.get(key);
            if (value != null && StringUtils.isNotBlank(String.valueOf(value)))
            {
                return String.valueOf(value).trim();
            }
        }
        return null;
    }

    private String normalizeStatus(String raw)
    {
        if (StringUtils.isBlank(raw))
        {
            return "0";
        }
        String value = raw.trim();
        String lower = value.toLowerCase();
        if ("1".equals(value) || "离职".equals(value) || "退休".equals(value)
                || "left".equals(lower) || "resigned".equals(lower) || "inactive".equals(lower))
        {
            return "1";
        }
        return "0";
    }

    private String joinUrl(String baseUrl, String path)
    {
        String base = baseUrl.trim();
        while (base.endsWith("/"))
        {
            base = base.substring(0, base.length() - 1);
        }
        String suffix = path.trim();
        return suffix.startsWith("/") ? base + suffix : base + "/" + suffix;
    }
}
