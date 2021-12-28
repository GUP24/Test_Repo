CREATE PROCEDURE [STAGE].[sp_TrackChanges_AOL_DW_Load] 
        ( 
          @intClientID		 as int, 
          @intJobID			 as int, 
          @intJobRunLogID	 as int, 
          @intTestMode		 as int, 
          @intAuditMode		 as int,
          @intTrackChanges	 as int 
        ) 
 
 
AS 

/****************************************************************** 
Purpose :	This Proc will perform post-track change logic to the
			AOL DW Load
 
Inputs  :   ClientID 
			JobID 
			LoadLogID 
			TestMode 
			AuditMode 
 
Returns :   None 
 
Authors :	Jeremy Gannaway   08/09/2011
 
History: 
 
Notes: 

Example:	EXEC dbo.[sp_TrackChanges_Standard_Record8_DW_Load]	@intClientID=22021, 
														@intJobID=1555, 
														@intJobRunLogID =-1,
														@intTestMode=0,
														@intAuditMode=0,
														@intTrackChanges=1
														
*******************************************************************/ 
 
DECLARE @intError			int 
DECLARE @varMessage			varchar(2000) 
DECLARE @varSPName			varchar(100) 
DECLARE @varLogMsg			varchar(255)

SET  @varSPName = 'sp_TrackChanges_AOL_DW_Load' 

/************************************************************************* 
 Update Terms Already Reported 
*************************************************************************/ 
SET @varLogMsg = 'Update Terms Already Reported' 
 
UPDATE dw
SET mapErrorCode = 99
FROM dwMapRecord8 dw
	INNER JOIN dwMapRecord8Archive dwA
		ON dw.mapJobID = dwA.mapJobID
		AND dw.mapDirectionFlag = dwA.mapDirectionFlag
		AND dw.CustomerIdentifier = dwA.CustomerIdentifier 
		AND dw.EmployeeIdentifier = dwA.EmployeeIdentifier 
		AND dw.mapActionCode = dwA.mapActionCode
WHERE dw.mapJobID = @intJobID
	AND dw.mapDirectionFlag = 0
	AND dw.mapActionCode = 'T'
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/************************************************************************* 
 Dynamic Mapping 2
*************************************************************************/ 
SET @varLogMsg = 'Dynamic Mapping 2' 
 
EXEC sp_br_DataIO_DynamicMapping @intClientID, 
         @intJobID, 
         1, 
         @intJobRunLogID, 
         2

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Archive Data - sp_BATL_Archive_Table
*************************************************************************/ 
IF(@intTestMode = 0)
BEGIN

UPDATE dw
SET mapErrorCode = NULL
FROM dwMapRecord8 dw
WHERE dw.mapJobID = @intJobID
	AND dw.mapDirectionFlag = 0
	AND dw.mapActionCode = 'T'

DECLARE @fieldList varchar(8000)
SET @fieldList = 'mapRecordType,mapActionCode,CustomerIdentifier,EmployeeIdentifier,CompanyCode,RowBeginDate,RowBeginTime,AccountingCode,AccountingDescriptionText,AverageMICPEarningsAmount,BillingPropertyIdentifier,ChoiceCode,CommissionIndicator,Component
Code,CostCenterCode,DepartmentCode,DepartmentLocationText,DivisionIdentifier,DivisionName,EmployeeTypeCode,EthnicGroupCode,FullTimePartTimeCode,FunctionalAreaDescriptionText,GradeCode,GrossBenefitAmount,HighestEducationLevelCode,HumanResourcesGeographicLo
cationCode,HumanResourcesRepName,LastIncreaseDate,LobIdentifier,LocationCode,ManagerElectronicAddressText,ManagerIdentifier,ManagerName,ManagerPhoneNumberText,NetPayableAmount,OccupationCode,OrganizationGroupIdentifier,PayFrequencyCode,PayGroupIdentifier,
PhoneNumberText,PayrollEmployeeIdentifier,PlanCode,PositionEntryCode,ProfessionalExperienceDate,SectorCode,SubscriberIdentifier,SupervisorIdentifier,TaxLocationDescriptionText,TerminationCode,TerminationDescriptionText,WagePeriodIdentifier,WageRate,Walker
FunctionalAreaAddress,WBSCode,WorkersCompensationLocationCode,DepartmentDescriptionText,DivisionCode,JobCode,JobDescriptionText,WarehouseActionCode,WarehouseCurrentRowIndicator,WarehouseLoadTimestamp,TaxpayerIdentifier'

SET  @varLogMsg = 'sp_BATL_Archive_Table'

EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1549, 'CustomerIdentifier,EmployeeIdentifier', 1, 0, 0, @fieldList

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
END

	
RETURN

ERRORHANDLER: 
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
