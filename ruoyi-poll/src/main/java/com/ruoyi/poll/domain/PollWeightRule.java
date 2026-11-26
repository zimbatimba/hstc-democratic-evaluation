package com.ruoyi.poll.domain;

import java.math.BigDecimal;
import org.apache.commons.lang3.builder.ToStringBuilder;
import org.apache.commons.lang3.builder.ToStringStyle;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 权重规则对象 poll_weight_rule
 * <p>
 * 老库把「好 1.0 / 较好 0.8 / 一般 0.6 / 较差 0.4 / 差 0.2」写死在 JSP 里；
 * 这张表补的是另一层 ——「谁的评价算多少权重」：按单位类型 + 评价主体查一行。
 *
 * @author ruoyi
 * @since 2026-10-30
 */
public class PollWeightRule extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 主键 */
    private Long id;

    /** 单位类型: 1-教学科研, 2-党政教辅 */
    @Excel(name = "单位类型", readConverterExp = "1=教学科研,2=党政教辅")
    private Long deptType;

    /** 评价主体: BEN-本单位, MID-中层, LEADER-校领导 */
    @Excel(name = "评价主体", readConverterExp = "BEN=本单位,MID=中层,LEADER=校领导")
    private String identityType;

    /** 权重(如0.40) */
    @Excel(name = "权重")
    private BigDecimal weight;

    public void setId(Long id)
    {
        this.id = id;
    }

    public Long getId()
    {
        return id;
    }

    public void setDeptType(Long deptType)
    {
        this.deptType = deptType;
    }

    public Long getDeptType()
    {
        return deptType;
    }

    public void setIdentityType(String identityType)
    {
        this.identityType = identityType;
    }

    public String getIdentityType()
    {
        return identityType;
    }

    public void setWeight(BigDecimal weight)
    {
        this.weight = weight;
    }

    public BigDecimal getWeight()
    {
        return weight;
    }

    @Override
    public String toString() {
        return new ToStringBuilder(this, ToStringStyle.MULTI_LINE_STYLE)
            .append("id", getId())
            .append("deptType", getDeptType())
            .append("identityType", getIdentityType())
            .append("weight", getWeight())
            .toString();
    }
}