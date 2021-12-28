CREATE PROCEDURE stage.sp_TrackChanges_HcaMercer_DW_Load 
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
			HCA Mercer DW Load
 
Inputs  :   ClientID 
			JobID 
			LoadLogID 
			TestMode 
			AuditMode 
			Print SQL Only 
 
Returns :   None 
 
Authors :	Jeremy Gannaway   05/09/2011
 
History: 
 
Notes: 

Example:	EXEC dbo.[sp_TrackChanges_Standard_Record8_DW_Load]	@intClientID=20018, 
														@intJobID=1584, 
														@intJobRunLogID =-1,
														@intTestMode=0,
														@intAuditMode=0,
														@intTrackChanges=1
														
*******************************************************************/ 
 
DECLARE @intError			int 
DECLARE @varMessage			varchar(2000) 
DECLARE @varSPName			varchar(100) 
DECLARE @varLogMsg			varchar(255)

SET  @varSPName = 'sp_TrackChanges_HcaMercer_DW_Load' 

/************************************************************************* 
 Update Terms Already Reported 
*************************************************************************/ 
SET @varLogMsg = 'Update Terms Already Reported' 
 
DELETE dw
FROM dwMapRecord8 dw
	INNER JOIN dwMapRecord8ArchiveHistory dwA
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

DECLARE @fieldList varchar(8000)
SET @fieldList = 'mapRecordType,mapActionCode,CustomerIdentifier,EmployeeIdentifier,RowBeginDate,RowBeginTime,AccidentStateCode,CaseNumberIdentifier,
				  DiagnosisConditionDescriptionText,ElectronicAddressText,FacilityCode,FaxNumberText,FirstOfficeVisitDate,HomePhoneNumberText,LastHireDate,
				  LastWorkedDate,LeaveStartDate,MedicalCategoryDescriptionText,MiddleInitialName,NextTreatmentDate,ProviderCityName,ProviderFaxNumberText,
				  ProviderFirstGivenName,ProviderLastName,ProviderMiddleInitialName,ProviderPhoneNumberText,ProviderPostalCode,ProviderStateCode,SupervisorName,
				  SupervisorPhoneNumberText,TaxpayerIdentifier,TaxpayerTypeCode,WorkPhoneNumberText,WorkedHoursQuantity,DepartmentDescriptionText,JobCode,
				  JobDescriptionText,WarehouseActionCode,WarehouseCurrentRowIndicator,WarehouseLoadTimestamp'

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
