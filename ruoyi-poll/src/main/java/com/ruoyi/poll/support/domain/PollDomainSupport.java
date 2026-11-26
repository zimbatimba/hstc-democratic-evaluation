package com.ruoyi.poll.support.domain;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.function.Consumer;

import com.ruoyi.common.utils.StringUtils;

/**
 * 域层公共支撑：批量写入、比率、公共字段校验
 * <p>
 * 只放"与具体域无关"的通用逻辑；域特有规则仍在各域实现内。
 */
public final class PollDomainSupport
{
    /** 批量写入大小 */
    public static final int BATCH_SIZE = 500;

    private PollDomainSupport()
    {
    }

    /** 分批写入：避免单条 SQL 过大 */
    public static <E> void insertInBatches(List<E> list, int batchSize, Consumer<List<E>> inserter)
    {
        if (list == null || list.isEmpty())
        {
            return;
        }
        int size = batchSize <= 0 ? BATCH_SIZE : batchSize;
        for (int i = 0; i < list.size(); i += size)
        {
            inserter.accept(list.subList(i, Math.min(i + size, list.size())));
        }
    }

    /** 百分比，保留 2 位；总数为 0 返回 0.00 */
    public static BigDecimal rate(long part, long total)
    {
        if (total <= 0)
        {
            return BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP);
        }
        return BigDecimal.valueOf(part * 100L).divide(BigDecimal.valueOf(total), 2, RoundingMode.HALF_UP);
    }

    public static boolean isValidDeptType(String deptType)
    {
        return StringUtils.isEmpty(deptType) || "1".equals(deptType) || "2".equals(deptType);
    }

    public static boolean isValidStatus(String status)
    {
        return StringUtils.isEmpty(status) || "0".equals(status) || "1".equals(status);
    }

    /** 单位类型校验（导入用），返回错误文案 */
    public static String validateDeptType(String deptType)
    {
        return isValidDeptType(deptType) ? null : "单位类型只能是 1/2";
    }

    /** 状态校验（导入用），返回错误文案 */
    public static String validateStatus(String status)
    {
        return isValidStatus(status) ? null : "状态只能是 0/1";
    }
}