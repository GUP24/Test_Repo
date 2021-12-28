SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeWaitingRulesList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeWaitingRulesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeWaitingRulesList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeWaitingRulesList    Script Date: 05/01/2002 3:08:18 PM ******/

CREATE Procedure stp_S_eeWaitingRulesList
	@RuleTypeFlag tinyint = 0,
	@CNFServerInfoID int
	WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/21/2002 
	Created By		: Yogesh P
	Description		: This Procedure returns a list of WaitingRules based on the RuleTypeFlag

	Modification Date	: 2/25/2003
	Modified By		: Yogesh
	Description		: Th waiting rule does not reference the Evaluation and the join between timing is now outer
**/

/** Test Variable Definition

Declare @RuleTypeFlag tinyint
Declare @CNFServerInfoID int

Set @RuleTypeFlag = 0
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(750)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd ='Select eew.eeWaitingRulesID,eew.Name,eew.RuleTypeFlag,eew.NbofDays,eew.NbofMonths,eew.eeTimingsID,
			eet.eeTimingsName,eew.eeEvaluationID,eew.AsOfMonth,eew.AsOfDay
			from '+ltrim(@CampDBName)+'.dbo.eeWaitingRules eew LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.eeTimings eet
			ON eew.eeTimingsID = eet.eeTimingsID Where eew.RuleTypeFlag IN ('+ltrim(@RuleTypeFlag)+',0) Order By eew.Name '
		--For 5.0
/**
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEvaluation eee ON eew.eeEvaluationID = eee.eeEvaluationID
			
**/
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_eeWaitingRulesList to configuser
GO
 

