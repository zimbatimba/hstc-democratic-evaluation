package com.ruoyi.poll.domain;

import org.apache.commons.lang3.builder.ToStringBuilder;
import org.apache.commons.lang3.builder.ToStringStyle;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 测评任务对象 poll_task
 * <p>
 * 说明：一个任务 = 一届测评（年度 + 类型）。老库没有这张表，靠「每年重建一遍数据」模拟年度，
 * 现在用 task_id 把每一届的数据天然隔开。
 *
 * @author ruoyi
 * @since 2026-10-30
 */
public class PollTask extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 任务ID */
    private Long id;

    /** 任务名称 (如:2024年干部民主测评) */
    @Excel(name = "任务名称")
    private String taskName;

    /** 年度 (如:2024) */
    @Excel(name = "年度")
    private String taskYear;

    /** 任务类型: 1-评班子, 2-评干部 */
    @Excel(name = "任务类型", readConverterExp = "1=评班子,2=评干部")
    private Long targetType;

    /** 状态: 0-进行中, 1-已结束 */
    @Excel(name = "状态", readConverterExp = "0=进行中,1=已结束")
    private Long status;

    public void setId(Long id)
    {
        this.id = id;
    }

    public Long getId()
    {
        return id;
    }

    public void setTaskName(String taskName)
    {
        this.taskName = taskName;
    }

    public String getTaskName()
    {
        return taskName;
    }

    public void setTaskYear(String taskYear)
    {
        this.taskYear = taskYear;
    }

    public String getTaskYear()
    {
        return taskYear;
    }

    public void setTargetType(Long targetType)
    {
        this.targetType = targetType;
    }

    public Long getTargetType()
    {
        return targetType;
    }

    public void setStatus(Long status)
    {
        this.status = status;
    }

    public Long getStatus()
    {
        return status;
    }

    @Override
    public String toString() {
        return new ToStringBuilder(this, ToStringStyle.MULTI_LINE_STYLE)
            .append("id", getId())
            .append("taskName", getTaskName())
            .append("taskYear", getTaskYear())
            .append("targetType", getTargetType())
            .append("status", getStatus())
            .append("createBy", getCreateBy())
            .append("createTime", getCreateTime())
            .toString();
    }
    /** 下发时冻结的权重规则 JSON，算分只认它，避免改规则影响往届 */
    private String weightJson;

    public String getWeightJson()
    {
        return weightJson;
    }

    public void setWeightJson(String weightJson)
    {
        this.weightJson = weightJson;
    }

    /** 所属届 */
    private Long batchId;

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    /** 归档时间（任务结束时写入） */
    private java.util.Date archiveTime;

    /** 归档操作人 */
    private String archiveBy;

    public java.util.Date getArchiveTime()
    {
        return archiveTime;
    }

    public void setArchiveTime(java.util.Date archiveTime)
    {
        this.archiveTime = archiveTime;
    }

    public String getArchiveBy()
    {
        return archiveBy;
    }

    public void setArchiveBy(String archiveBy)
    {
        this.archiveBy = archiveBy;
    }
}