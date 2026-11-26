package com.ruoyi.poll.domain.vo;

import java.util.Date;

/**
 * 已冻结权重的任务（权重页任务下拉）
 */
public class PollFrozenTaskVo
{
    private Long id;

    private Long batchId;

    private Integer targetType;

    private Integer status;

    /** 届名称 + 类型，如「2024年中层干部民主测评 · 班子」 */
    private String taskName;

    private Date archiveTime;

    public Long getId()
    {
        return id;
    }

    public void setId(Long id)
    {
        this.id = id;
    }

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    public Integer getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Integer targetType)
    {
        this.targetType = targetType;
    }

    public Integer getStatus()
    {
        return status;
    }

    public void setStatus(Integer status)
    {
        this.status = status;
    }

    public String getTaskName()
    {
        return taskName;
    }

    public void setTaskName(String taskName)
    {
        this.taskName = taskName;
    }

    public Date getArchiveTime()
    {
        return archiveTime;
    }

    public void setArchiveTime(Date archiveTime)
    {
        this.archiveTime = archiveTime;
    }
}
