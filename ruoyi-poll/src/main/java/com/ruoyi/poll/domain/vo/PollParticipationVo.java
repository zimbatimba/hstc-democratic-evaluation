package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;

/**
 * 对象参评率行
 */
public class PollParticipationVo
{
    private Long targetId;

    private String mc;

    private String szdw;

    /** 应收票数（该对象的待办数） */
    private Integer expected;

    /** 已收有效票数 */
    private Integer submitted;

    /** 参评率 %（保留 2 位） */
    private BigDecimal rate;

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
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
