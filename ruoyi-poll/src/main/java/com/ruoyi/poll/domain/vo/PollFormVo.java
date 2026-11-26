package com.ruoyi.poll.domain.vo;

import java.util.List;

/**
 * 测评表单详情：待填的那一条明细 + 对象信息 + 本次要填的评价项。
 * <p>
 * 评价项由后端按对象类型下发（班子 10 项、干部 5 项），前端不再写死。
 *
 * @author ruoyi
 */
public class PollFormVo extends PollEvalItem
{
    /** 本次要填的评价项（不含「总体评价」，它固定在最上面） */
    private List<PollItem> items;

    public List<PollItem> getItems()
    {
        return items;
    }

    public void setItems(List<PollItem> items)
    {
        this.items = items;
    }
}