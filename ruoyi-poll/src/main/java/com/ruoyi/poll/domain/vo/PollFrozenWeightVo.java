package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * 任务冻结的权重（M4）
 */
public class PollFrozenWeightVo
{
    private Long taskId;

    private Long batchId;

    private Long targetType;

    private Long status;

    private List<Item> weights = new ArrayList<>();

    public Long getTaskId()
    {
        return taskId;
    }

    public void setTaskId(Long taskId)
    {
        this.taskId = taskId;
    }

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    public Long getTargetType()
    {
        return targetType;
    }

    public void setTargetType(Long targetType)
    {
        this.targetType = targetType;
    }

    public Long getStatus()
    {
        return status;
    }

    public void setStatus(Long status)
    {
        this.status = status;
    }

    public List<Item> getWeights()
    {
        return weights;
    }

    public void setWeights(List<Item> weights)
    {
        this.weights = weights;
    }

    /** 一条冻结权重 */
    public static class Item
    {
        private Long deptType;

        private String identityType;

        private BigDecimal weight;

        public Long getDeptType()
        {
            return deptType;
        }

        public void setDeptType(Long deptType)
        {
            this.deptType = deptType;
        }

        public String getIdentityType()
        {
            return identityType;
        }

        public void setIdentityType(String identityType)
        {
            this.identityType = identityType;
        }

        public BigDecimal getWeight()
        {
            return weight;
        }

        public void setWeight(BigDecimal weight)
        {
            this.weight = weight;
        }
    }
}