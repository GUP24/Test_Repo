IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_U_FastAppStatus_AE]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_U_FastAppStatus_AE]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_U_FastAppStatus_AE
	@intPersonID int,
	@intProductID int,
	@intOptionID int,
	@inteeEventID int,
	@vSessionID varchar(255),
	@EOIStatus tinyint,
	@dtEffectiveDate smalldatetime,
	@intAuditLogonID int,
	@FastAppStatus tinyint
	
AS


/**********************************************************************************************************************************************
	--ProcedureName	: stp_U_FastAppStatus_AE
		-- Purpose	: This stored procedure updates the FastAppLog and any pending EOI accordingly.
		-- Notes	: { special notes like Spec--ID \ Request ID\TD# for this procedure }
		-- Created By	: yogesh
		-- Created On	: 7/27/2005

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
Declare @FastAppProductType tinyint
Declare @nullstr varchar(10)
--End Variable Declaration


-- Begin Variable Initialization
Set @nullstr = Null
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON

	Select @FastAppProductType = FastAppProductType from NextYearProducts Where ProductsID = @intProductID
	
	Update CampusFastAppLog
		Set	FastAppStatusFlag = @FastAppStatus,
			EffectiveDate = @dtEffectiveDate,
			AuditLogonID = @intAuditLogonID
	Where 	SessionID = @vSessionID and 
			PersonsID = @intPersonID and 
			ProductsID = @intProductID and 
			OptionsID = @intOptionID and 
			eeEventsID = @inteeEventID
	
		-- Changing the required elements in the PendingPersCoverage table
	Update NextYearPendingPersCoverage
		Set FastAppStatusFlag = @EOIStatus,
			eeApprovalFlagID = Case When (eeApprovalFlagID = 2 and @EOIStatus = 2) Then 1 
									Else eeApprovalFlagID
								End,
			ApprovedBy  = Case When (eeApprovalFlagID in (2,3) and @EOIStatus = 2) Then -11 Else @nullstr End,
			ApprovalDate = Case When (eeApprovalFlagID in (2,3) and @EOIStatus = 2) Then convert(varchar(10),getdate(),101) Else @nullstr End,
			CoverageBeginDate =  Case When (CoverageBeginDate = CoverageChangeDate and 	CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
										Else CoverageBeginDate 
									End,
			CoverageChangeDate = Case When (CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
										Else CoverageChangeDate 
									End,
			CoverageCostChangeDate = Case When (CoverageCostChangeDate = CoverageChangeDate and CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
										Else CoverageCostChangeDate 
									End,
			ProductStartDate = Case When (ProductStartDate = CoverageChangeDate and CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
										Else ProductStartDate
									End,
			CarrierStartDate = Case When (CarrierStartDate = CoverageChangeDate and CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
										Else CarrierStartDate
									End,
			
			AuditLogonID = @intAuditLogonID
	Where 	PersonsID = @intPersonID and 
			ProductsID = @intProductID and
			OptionsID = @intOptionID and
			eeEventID = @inteeEventID and
			eeElectionTypeID <> 16
	
	-- Dependency EOI should be approved if the EE election is being approved
	If @EOIStatus = 2 and @FastAppProductType = 1 and
		Exists (Select * from NextYearPendingPersCoverage where PersonsID = @intPersonID and eeElectionTypeID = 16 and 
								eeEventID = @inteeEventID)
		Update NextYearPendingPersCoverage
			Set eeApprovalFlagID = Case When (eeApprovalFlagID = 2 and @EOIStatus = 2) Then 1 
										Else eeApprovalFlagID
									End,
				ApprovedBy  = Case When (eeApprovalFlagID in (2,3) and @EOIStatus = 2) Then -11 Else @nullstr End,
				ApprovalDate = Case When (eeApprovalFlagID in (2,3) and @EOIStatus = 2) Then convert(varchar(10),getdate(),101) Else @nullstr End,
				AuditLogonID = @intAuditLogonID,
				CoverageBeginDate =  Case When (CoverageBeginDate = CoverageChangeDate and 	CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
											Else CoverageBeginDate 
										End,
				CoverageChangeDate = Case When (CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
											Else CoverageChangeDate 
										End,
				CoverageCostChangeDate = Case When (CoverageCostChangeDate = CoverageChangeDate and CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
											Else CoverageCostChangeDate 
										End,
				ProductStartDate = Case When (ProductStartDate = CoverageChangeDate and CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
											Else ProductStartDate
										End,
				CarrierStartDate = Case When (CarrierStartDate = CoverageChangeDate and CoverageChangeDate < @dtEffectiveDate and @EOIStatus = 2) Then @dtEffectiveDate
											Else CarrierStartDate
										End
		Where 	PersonsID = @intPersonID and 
				eeEventID = @inteeEventID and
				eeElectionTypeID = 16
		
	
END
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
