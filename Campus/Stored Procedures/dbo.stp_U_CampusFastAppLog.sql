IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_U_FastAppStatus]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_U_FastAppStatus]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_U_FastAppStatus
	@intPersonID int,
	@intProductID int,
	@intOptionID int,
	@inteeEventID int
	@vSessionID varchar(255)
	@EOI_Status tinyint,
	@dtEffectiveDate smalldatetime,
	@intAuditLogonID int
	
AS


/**********************************************************************************************************************************************
	--ProcedureName	: stp_U_FastAppStatus
		-- Purpose	: { brief procedure description }
		-- Notes	: { special notes like Spec--ID \ Request ID\TD# for this procedure }
		-- Created By	: { developer name }
		-- Created On	: { Date this stored procedure was created }

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}

**********************************************************************************************************************************************/

--Begin Test Code 
/**
	declare any input\output variables used to test this procedure
**/
-- End Test Code


--Begin Variable Declaration
--End Variable Declaration


-- Begin Variable Initialization
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON

	Update cfl
		Set	FastAppStatusFlag = @EOI_Status,
			EffectiveDate = @dtEffectiveDate,
			AuditLogonID = @intAuditLogonID
	from CampusFastAppLog cfl
	Where 	SessionID = @vSessionID and 
			PersonsID = @intPersonID and 
			ProductsID = @intProductID and 
			OptionsID = @intOptionID and 
			eeEventsID = @inteeEventID
	
	Update PendingPersCoverage
		Set FastAppStatusFlag = @EOI_Status
	Where 	PersonsID = @intPersonID and 
			ProductID = @intProductID and
			OptionsID = @intOptionID and
			eeEventID = @inteeEventID
			eeElectionTypeID <> 16
			

END
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
