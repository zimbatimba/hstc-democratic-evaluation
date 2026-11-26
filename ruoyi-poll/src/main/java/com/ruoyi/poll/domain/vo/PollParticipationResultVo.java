package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * 参评率（M7）：整体 + 对象明细
 */
public class PollParticipationResultVo
{
    private Long taskId;

    private Total total;

    private List<PollParticipationVo> targets = new ArrayList<>();

    public Long getTaskId()
    {
        return taskId;
    }

    public void setTaskId(Long taskId)
    {
        this.taskId = taskId;
    }

    public Total getTotal()
    {
        return total;
    }

    public void setTotal(Total total)
    {
        this.total = total;
    }

    public List<PollParticipationVo> getTargets()
    {
        return targets;
    }

    public void setTargets(List<PollParticipationVo> targets)
    {
        this.targets = targets;
    }

    /** 整体参评率 */
    public static class Total
    {
        private int expected;

        private int submitted;

        private BigDecimal rate;

        public int getExpected()
        {
            return expected;
        }

        public void setExpected(int expected)
        {
            this.expected = expected;
        }

        public int getSubmitted()
        {
            return submitted;
        }

        public void setSubmitted(int submitted)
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
}