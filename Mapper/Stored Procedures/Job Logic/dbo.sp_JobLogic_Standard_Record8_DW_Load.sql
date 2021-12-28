CREATE PROCEDURE	stage.sp_JobLogic_Standard_Record8_DW_Load
						(  
							@intClientID	  	as int,   
							@intJobID    		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode  		as int,  
							@intAuditMode  		as int,  
							@intTrackChanges	as int  
						)  


AS

/******************************************************************
Purpose :	This Proc will run standard logic for Record8 DW Load Jobs			

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Jeremy Gannaway			04/15/2011

History:	

Notes:		

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE @vcRegValue				varchar(255) 

/*
DECLARE	@intClientID		int
DECLARE	@intJobID			int
DECLARE	@intJobRunLogID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int
DECLARE @intSystemID		int

SET 	@intClientID		= 20026
SET		@intJobID 			= 1548
SET		@intJobRunLogID		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
SEt		@intSystemID		= 3

exec sp_JobLogic_Standard_Record8_DW_Load
							@intClientID	  	,   
							@intJobID    		,
							@intSystemID		,
							@intJobRunLogID		,
							@intTestMode  		,  
							@intAuditMode  		,  
							@intTrackChanges	  
*/

SET @varSPName	= 'sp_JobLogic_Standard_Record8_DW_Load'	

/*************************************************************************
 Scrub DEV Data
*************************************************************************/ 
IF ((SELECT DatabaseName FROM mapServerAddresses WHERE mapServerAddressesID = 10) = 'DEVELOPMENT')
BEGIN
	
	SET @varLogMsg = 'Scrubb DEV Data'  
	
	UPDATE dwMapRecord8
	SET EmployeeIdentifier = EmployeeIdentifier + SPACE(20)
	WHERE mapJobID = @intJobID
	
	--scrubb empid		
	UPDATE DW
	SET EmployeeIdentifier = RIGHT(EmployeeIdentifier, 1) + 
							SUBSTRING(EmployeeIdentifier, 4, 1) + 
							SUBSTRING(EmployeeIdentifier, 2, 1) + 
							SUBSTRING(EmployeeIdentifier, 16, 1) + 
							SUBSTRING(EmployeeIdentifier, 18, 1) + 
							SUBSTRING(EmployeeIdentifier, 5, 1) + 
							SUBSTRING(EmployeeIdentifier, 3, 1) + 
							SUBSTRING(EmployeeIdentifier, 17, 1) + 
							SUBSTRING(EmployeeIdentifier, 19, 1) + 
							SUBSTRING(EmployeeIdentifier, 7, 1) + 
							SUBSTRING(EmployeeIdentifier, 9, 1) + 
							SUBSTRING(EmployeeIdentifier, 15, 1) + 
							SUBSTRING(EmployeeIdentifier, 13, 1) + 
							SUBSTRING(EmployeeIdentifier, 6, 1) + 
							SUBSTRING(EmployeeIdentifier, 8, 1) + 
							SUBSTRING(EmployeeIdentifier, 14, 1) + 
							SUBSTRING(EmployeeIdentifier, 12, 1) + 
							SUBSTRING(EmployeeIdentifier, 10, 1) + 
							SUBSTRING(EmployeeIdentifier, 11, 1) + 
							LEFT(EmployeeIdentifier, 1)
	FROM dwMapRecord8 DW
	WHERE mapJobID = @intJobID
		
	UPDATE dwMapRecord8
	SET EmployeeIdentifier = CASE 
		WHEN EmployeeIdentifier IS NOT NULL 
		THEN  REPLACE(EmployeeIdentifier, ' ', '') 
		END,
		CityName  = CASE 
		WHEN CityName  IS NOT NULL 
		THEN  'Chattanooga' 
		END,
		FirstGivenName  = CASE 
		WHEN FirstGivenName  IS NOT NULL 
		THEN  'Ileen' 
		END,
		FirstLineAddress  = CASE 
		WHEN FirstLineAddress  IS NOT NULL 
		THEN  '1 Fountain Sq' 
		END,
		LastName  = CASE 
		WHEN LastName  IS NOT NULL 
		THEN  'Dover' 
		END,
		PostalCode  = CASE 
		WHEN PostalCode  IS NOT NULL 
		THEN  '37363-9290' 
		END,
		SecondLineAddress  = CASE 
		WHEN SecondLineAddress  IS NOT NULL 
		THEN  'Suite 25' 
		END,
		StateCode  = CASE 
		WHEN StateCode  IS NOT NULL 
		THEN  'TN' 
		END,
		WorkStateCode  = CASE 
		WHEN WorkStateCode  IS NOT NULL 
		THEN  'TN' 
		END,
		FICATaxableIdentifier  = CASE 
		WHEN FICATaxableIdentifier  IS NOT NULL 
		THEN  '999999999' 
		END,
		AccidentStateCode  = CASE 
		WHEN AccidentStateCode  IS NOT NULL 
		THEN  'TN' 
		END,
		ElectronicAddressText  = CASE 
		WHEN ElectronicAddressText  IS NOT NULL 
		THEN  'test@unum.com' 
		END,
		FaxNumberText  = CASE 
		WHEN FaxNumberText  IS NOT NULL 
		THEN  '123-456-7890' 
		END,
		HomePhoneNumberText  = CASE 
		WHEN HomePhoneNumberText  IS NOT NULL 
		THEN  '123-456-7890' 
		END,
		ProviderCityName  = CASE 
		WHEN ProviderCityName  IS NOT NULL 
		THEN  'Chattanooga' 
		END,
		ProviderFaxNumberText  = CASE 
		WHEN ProviderFaxNumberText  IS NOT NULL 
		THEN  '123-456-7890' 
		END,
		ProviderFirstGivenName  = CASE 
		WHEN ProviderFirstGivenName  IS NOT NULL 
		THEN  'John' 
		END,
		ProviderLastName  = CASE 
		WHEN ProviderLastName  IS NOT NULL 
		THEN  'Smith' 
		END,
		ProviderPhoneNumberText  = CASE 
		WHEN ProviderPhoneNumberText  IS NOT NULL 
		THEN  '123-456-7890' 
		END,
		ProviderPostalCode  = CASE 
		WHEN ProviderPostalCode  IS NOT NULL 
		THEN  '37405' 
		END,
		ProviderStateCode  = CASE 
		WHEN ProviderStateCode  IS NOT NULL 
		THEN  'TN' 
		END,
		SupervisorName  = CASE 
		WHEN SupervisorName  IS NOT NULL 
		THEN  'Joe Schmoe' 
		END,
		SupervisorPhoneNumberText  = CASE 
		WHEN SupervisorPhoneNumberText  IS NOT NULL 
		THEN  '123-456-7890' 
		END,
		TaxpayerIdentifier  = CASE 
		WHEN TaxpayerIdentifier  IS NOT NULL 
		THEN  '999999999' 
		END,
		TaxpayerTypeCode  = CASE 
		WHEN TaxpayerTypeCode  IS NOT NULL 
		THEN  '999999999' 
		END,
		WorkPhoneNumberText  = CASE 
		WHEN WorkPhoneNumberText  IS NOT NULL 
		THEN  '123-456-7890' 
		END
	WHERE mapJobID = @intJobID	
	
	DELETE
	FROM DataIOGeneric
	WHERE mapJobID = @intJobID		
	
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
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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