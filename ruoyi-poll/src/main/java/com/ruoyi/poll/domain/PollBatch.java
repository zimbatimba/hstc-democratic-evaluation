package com.ruoyi.poll.domain;

import java.util.Date;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 测评届次
 */
public class PollBatch extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    private Long id;

    /** 届名称（自己填，唯一） */
    private String batchName;

    /** 年份标签，可为空 */
    private String batchYear;

    /** 0 进行中 / 1 已结束 */
    private Integer status;

    /** 更新时间（由库 ON UPDATE 维护） */
    private Date updateTime;

    public Long getId()
    {
        return id;
    }

    public void setId(Long id)
    {
        this.id = id;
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

    public Integer getStatus()
    {
        return status;
    }

    public void setStatus(Integer status)
    {
        this.status = status;
    }

    public Date getUpdateTime()
    {
        return updateTime;
    }

    public void setUpdateTime(Date updateTime)
    {
        this.updateTime = updateTime;
    }
}
