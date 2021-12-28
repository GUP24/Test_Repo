if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_P_AppPersonCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_AppPersonCoverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_P_AppPersonCoverage 
	@intAppPersonRecordID int,
	@intPersonsID int,
	@intProductsID int
AS

/********************************************************************************
PURPOSE		: Move records to PersonCoverage when the coverage dates have been satisified
CAMPUS VERSION	: 6.6
DATE CREATED	: 5/6/2005
AUTHOR		: Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/

BEGIN
	SET NOCOUNT ON

	-- When the update occurs, the AppPersonCoverage trigger will move it to PersonCoverage
	UPDATE 	AppPersonCoverage 
	SET 	eeApprovalFlagID = 1  
	WHERE 	AppPersonRecordID = @intAppPersonRecordID
		AND PersonsID= @intPersonsID 
		AND ProductsID = @intProductsID 
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

