SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeRoundingRulesList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeRoundingRulesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeRoundingRulesList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeRoundingRulesList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_eeRoundingRulesList
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/15/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of eeRoundingRules

	Modification Date	: 5/2/2005
	Modified By		: Steven
	Description		: DisplayOrder
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select eerr.eeRoundingRulesID,eerr.RoundingLabel,eerr.eeRoundingDirectionsID,eerd.Name as RoundingDirectionsName, eerr.RoundingPrecision 
			from '+ltrim(@CampDBName)+'.dbo.eeRoundingRules eerr INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeRoundingDirections eerd
			ON eerr.eeRoundingDirectionsID = eerd.eeRoundingDirectionsID order by eerr.DisplayOrder'

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

