package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;

/**
 * 任务进度（M5）
 * <p>
 * 替代原先的 Map&lt;String,Object&gt;：字段即契约，Swagger 可生成、前端有类型、改名有编译期保护。
 */
public class PollTaskProgressVo
{
    private Long taskId;

    private String taskName;

    /** 1-班子, 2-干部 */
    private Long targetType;

    /** 应评条数（明细数） */
    private int total;

    /** 已交条数 */
    private int submitted;

    /** 结果行数 */
    private int resultCount;

    /** 完成率 %，保留 2 位 */
    private BigDecimal rate;

    /** 对账：已交 == 结果行数 */
    private boolean consistent;

    public Long getTaskId()
    {
        return taskId;
    }

    public void setTaskId(Long taskId)
    {
        this.taskId = taskId;
    }

    public String getTaskName()
    {
        return taskName;
    }

    public void setTaskName(String taskName)
    {
        this.taskName = taskName;
    }

    public Long getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Long targetType)
    {
        this.targetType = targetType;
    }

    public int getTotal()
    {
        return total;
    }

    public void setTotal(int total)
    {
        this.total = total;
    }

    public int getSubmitted()
    {
        return submitted;
    }

    public void setSubmitted(int submitted)
    {
        this.submitted = submitted;
    }

    public int getResultCount()
    {
        return resultCount;
    }

    public void setResultCount(int resultCount)
    {
        this.resultCount = resultCount;
    }

    public BigDecimal getRate()
    {
        return rate;
    }

    public void setRate(BigDecimal rate)
    {
        this.rate = rate;
    }

    public boolean isConsistent()
    {
        return consistent;
    }

    public void setConsistent(boolean consistent)
    {
        this.consistent = consistent;
    }
}