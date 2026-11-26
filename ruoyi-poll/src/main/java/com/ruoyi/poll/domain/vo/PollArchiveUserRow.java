package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;

/**
 * 评议人历届参评记录
 */
public class PollArchiveUserRow
{
    private Long batchId;

    private String batchName;

    private String batchYear;

    private Integer targetType;

    private String identityType;

    /** 应评条数 */
    private Integer expected;

    /** 已交条数 */
    private Integer submitted;

    /** 完成率 % */
    private BigDecimal rate;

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

    public Integer getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Integer targetType)
    {
        this.targetType = targetType;
    }

    public String getIdentityType()
    {
        return identityType;
    }

    public void setIdentityType(String identityType)
    {
        this.identityType = identityType;
    }

    public Integer getExpected()
    {
        return expected;
    }

    public void setExpected(Integer expected)
    {
        this.expected = expected;
    }

    public Integer getSubmitted()
    {
        return submitted;
    }

    public void setSubmitted(Integer submitted)
    {
        this.submitted = submitted;
    }

    public BigDecimal getRate()
    {
        return rate;
    }

    public void setRate(BigDecimal rate)
    {
        this.rate = rate;
    }
}
