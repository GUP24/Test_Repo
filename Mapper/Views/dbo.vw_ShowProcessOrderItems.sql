if exists (select * from sysobjects where id = object_id(N'[dbo].[vw_ShowProcessOrderItems]') and OBJECTPROPERTY(id, N'IsView') = 1)
drop view [dbo].[vw_ShowProcessOrderItems]
GO


CREATE VIEW dbo.vw_ShowProcessOrderItems

AS

SELECT	MPO.mapProcessOrderID,
		MPO.mapEmployersID,
		MPO.mapJobsID,
		MPO.mapFunctionsID,
		MF.FunctionName,
		MPO.ProcessOrder,
		MPO.ProcessDescription
FROM	mapProcessOrder MPO
		INNER JOIN mapFunctions MF on MPO.mapFunctionsID = MF.mapFunctionsID
WHERE	ActiveProcess = 1
		




