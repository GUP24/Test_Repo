IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_I_CampusFastAppLog]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_I_CampusFastAppLog]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_I_CampusFastAppLog
	@vSessionID varchar(255),
	@iPersonID int,
	@iProductID int,
	@iOptionID int,
	@dcVolume decimal(18,4),
	@dcUWVolume decimal(18,4),
	@ieeEventID int,
	@dtEventDate smalldatetime,
	@dtEffectiveDate smalldatetime,
	@iAuditLogonID int
	
AS


/**********************************************************************************************************************************************
	--ProcedureName	: stp_I_CampusFastAppLog
		-- Purpose	: { brief procedure description }
		-- Notes	: { special notes like Spec--ID \ Request ID\TD# for this procedure }
		-- Created By	: yogesh
		-- Created On	: 7/21/2005

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}

**********************************************************************************************************************************************/

--Begin Test Code 
/**
	declare any input\output variables used to test this procedure

Declare	@vSessionID varchar(255),
		@iPersonID int,
		@iProductID int,
		@iOptionID int,
		@dcVolume decimal(18,4),
		@dcUWVolume decimal(18,4),
		@ieeEventID int,
		@dtEventDate smalldatetime,
		@dtEffectiveDate smalldatetime,
		@iAuditLogonID int
		
SELECT	@vSessionID  = "12345",
		@iPersonID  = 237202,
		@iProductID  = 404,
		@iOptionID  = 1521,
		@dcVolume  = 210000,
		@dcUWVolume  = 60000,
		@ieeEventID  = 35,
		@dtEventDate  = '5/7/2005',
		@dtEffectiveDate  = '6/1/2005',
		@iAuditLogonID  = -33
		



**/
-- End Test Code


--Begin Variable Declaration
--End Variable Declaration


-- Begin Variable Initialization
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON

	Insert into CampusFastAppLog (SessionID,PersonsID,ProductsID,OptionsID,TotalVolume,UnderwritingVolume,
									eeEventsID,EventDate,EffectiveDate,FastAppStatusFlag,AuditLogonID)
	Values (@vSessionID,@iPersonID,@iProductID,@iOptionID,@dcVolume,@dcUWVolume,@ieeEventID,@dtEventDate,
			@dtEffectiveDate,1,@iAuditLogonID)
	
	Update PendingPersCoverage
		Set FastAppStatusFlag = 1,
			AuditLogonID = @iAuditLogonID
	Where 	PersonsID = @iPersonID and 
			ProductsID = @iProductID and
			OptionsID = @iOptionID and
			eeElectionTypeID != 16
END
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
