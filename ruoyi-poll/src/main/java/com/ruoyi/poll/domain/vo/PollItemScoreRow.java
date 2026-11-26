package com.ruoyi.poll.domain.vo;

import com.ruoyi.common.annotation.Excel;

/**
 * 分项得票行（Excel 长表：一个对象 × 一个评价项 = 一行）
 * <p>
 * 导出后学校可以直接做透视表：按对象看各项得票，按项看各对象对比。
 *
 * @author ruoyi
 */
public class PollItemScoreRow
{
    /** 测评对象 */
    @Excel(name = "测评对象")
    private String mc;

    /** 所在单位 */
    @Excel(name = "所在单位")
    private String szdw;

    /** 评价项 */
    @Excel(name = "评价项")
    private String itemName;

    /** 好 */
    @Excel(name = "好")
    private Integer levelA;

    /** 较好 */
    @Excel(name = "较好")
    private Integer levelB;

    /** 一般 */
    @Excel(name = "一般")
    private Integer levelC;

    /** 较差 */
    @Excel(name = "较差")
    private Integer levelD;

    /** 差 */
    @Excel(name = "差")
    private Integer levelE;

    /** 该项有效份数 */
    @Excel(name = "有效份数")
    private Integer forms;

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

    public String getItemName()
    {
        return itemName;
    }

    public void setItemName(String itemName)
    {
        this.itemName = itemName;
    }

    public Integer getLevelA()
    {
        return levelA;
    }

    public void setLevelA(Integer levelA)
    {
        this.levelA = levelA;
    }

    public Integer getLevelB()
    {
        return levelB;
    }

    public void setLevelB(Integer levelB)
    {
        this.levelB = levelB;
    }

    public Integer getLevelC()
    {
        return levelC;
    }

    public void setLevelC(Integer levelC)
    {
        this.levelC = levelC;
    }

    public Integer getLevelD()
    {
        return levelD;
    }

    public void setLevelD(Integer levelD)
    {
        this.levelD = levelD;
    }

    public Integer getLevelE()
    {
        return levelE;
    }

    public void setLevelE(Integer levelE)
    {
        this.levelE = levelE;
    }

    public Integer getForms()
    {
        return forms;
    }

    public void setForms(Integer forms)
    {
        this.forms = forms;
    }
}