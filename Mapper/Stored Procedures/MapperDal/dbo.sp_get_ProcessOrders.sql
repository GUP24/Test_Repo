CREATE PROCEDURE stage.sp_get_ProcessOrders
(
	@intJobID int
)

AS

/**********************************************************************
Purpose : This Proc will return the definition of the sp name passed in

Inputs	:

Returns	:

Authors	: Jeremy Gannaway	08/24/2014

History	:

Notes	:

**********************************************************************/

SELECT po.mapJobsID, po.mapEmployersID, po.ProcessOrder, po.ProcessDescription, mf.FunctionName, br.SQLorSP, po.mapFunctionsID
FROM mapProcessOrder po
	LEFT JOIN mapBusinessRules br
		ON po.mapJobsID = br.mapJobsID
		AND po.Value = br.mapBusinessRulesID
	LEFT JOIN mapFunctions mf
		ON po.mapFunctionsID = mf.mapFunctionsID
WHERE po.mapJobsID = @intJobID
ORDER BY po.ProcessOrder

RETURN

GO

EXEC DBA.StageToDbo

GO