package com.ruoyi.poll.support.domain;

import java.util.List;

/**
 * 对象导入模板方法
 * <p>
 * 「循环 + 行号 + 失败汇总 + 新增/更新计数」对两个域完全相同，
 * 只有「校验什么、归一化什么、按什么业务键查重」不同，用 Hooks 注入。
 * 版式约定：Excel 第 1 行表头，数据从第 2 行开始。
 */
public final class TargetImporter
{
    private TargetImporter()
    {
    }

    /** 域差异钩子 */
    public interface Hooks<T>
    {
        /** 行校验，返回错误文案；null 表示通过 */
        String validate(T row);

        /** 归一化（trim、默认值） */
        void normalize(T row);

        void setBatchId(T row, Long batchId);

        /** 业务唯一键：班子=名称，干部=工号 */
        String bizKey(T row);

        /** 按业务键查已存在实体；不存在返回 null */
        T findByBizKey(Long batchId, String bizKey);

        /** 取实体主键 */
        Long idOf(T row);

        void setId(T row, Long id);

        int insert(T row);

        int update(T row);
    }

    /**
     * 按业务键 upsert，逐行收集失败原因
     *
     * @return 结果文案，如「新增 3 条，更新 2 条，失败 1 条：第 5 行：…」
     */
    public static <T> String run(Long batchId, List<T> rows, Hooks<T> hooks)
    {
        if (rows == null || rows.isEmpty())
        {
            return "导入失败：表格里没有数据";
        }
        int insert = 0;
        int update = 0;
        StringBuilder fail = new StringBuilder();
        for (int i = 0; i < rows.size(); i++)
        {
            T row = rows.get(i);
            int lineNo = i + 2;
            if (row == null)
            {
                fail.append("第").append(lineNo).append("行：空行；");
                continue;
            }
            String error = hooks.validate(row);
            if (error != null)
            {
                fail.append("第").append(lineNo).append("行：").append(error).append("；");
                continue;
            }
            hooks.normalize(row);
            hooks.setBatchId(row, batchId);
            T exists = hooks.findByBizKey(batchId, hooks.bizKey(row));
            if (exists == null)
            {
                hooks.insert(row);
                insert++;
            }
            else
            {
                hooks.setId(row, hooks.idOf(exists));
                hooks.update(row);
                update++;
            }
        }
        return summary(insert, update, rows.size(), fail);
    }

    /** 统一结果文案 */
    public static String summary(int insert, int update, int total, StringBuilder fail)
    {
        String msg = "新增 " + insert + " 条，更新 " + update + " 条";
        if (fail.length() > 0)
        {
            msg += "，失败 " + (total - insert - update) + " 条：" + fail;
        }
        return msg;
    }
}