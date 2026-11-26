package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;

/**
 * 测评对象历届成绩（班子只有当前届）
 */
public class PollArchiveTargetRow
{
    private Long batchId;

    private String batchName;

    private String batchYear;

    private Long taskId;

    private Long targetId;

    private Integer targetType;

    private String mc;

    private String szdw;

    private String zw;

    /** 票数（快照或实时） */
    private Integer votes;

    /** 加权总分（快照或实时） */
    private BigDecimal totalScore;

    /** 任务是否已归档 */
    private Boolean archived;

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    public String getBatchName()
    {
        return batchName;
    }

    public void setBatchName(String batchName)
    {
        this.batchName = batchName;
    }

    public String getBatchYear()
    {
        return batchYear;
    }

    public void setBatchYear(String batchYear)
    {
        this.batchYear = batchYear;
    }

    public Long getTaskId()
    {
        return taskId;
    }

    public void setTaskId(Long taskId)
    {
        this.taskId = taskId;
    }

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
    }

    public Integer getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Integer targetType)
    {
        this.targetType = targetType;
    }

    public String getMc()
    {
        return mc;
    }

    public void setMc(String mc)
    {
        this.mc = mc;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getZw()
    {
        return zw;
    }

    public void setZw(String zw)
    {
        this.zw = zw;
    }

    public Integer getVotes()
    {
        return votes;
    }

    public void setVotes(Integer votes)
    {
        this.votes = votes;
    }

    public BigDecimal getTotalScore()
    {
        return totalScore;
    }

    public void setTotalScore(BigDecimal totalScore)
    {
        this.totalScore = totalScore;
    }

    public Boolean getArchived()
    {
        return archived;
    }

    public void setArchived(Boolean archived)
    {
        this.archived = archived;
    }
}
