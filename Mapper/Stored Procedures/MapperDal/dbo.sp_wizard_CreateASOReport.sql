CREATE PROCEDURE stage.sp_wizard_CreateASOReport
(		
		@varReportClientName varchar(255),
		@varPolicy varchar(50),
		@varBenefitType varchar(20),
		@varPayGroup varchar(20),
		@varDivisions varchar(255),
		@varPegs varchar(255),
		@varFilePassword varchar(50),
		@intPeriodFrequency int = NULL,
		@bitCreateDetailReport bit,
		@bitCreateSummaryReport bit
)  

AS

/******************************************************************  
Purpose :	This Proc will setup ASO Reports based on the inputs

Inputs  :   			  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		04/17/2012
  
History:    
 
Notes:  

*******************************************************************/  
SET NOCOUNT ON  

DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @intEmployerID		int
DECLARE @varJobClientName	varchar(255)

SET @intEmployerID = 300
SET @varJobClientName = @varReportClientName
SET @varSPName = 'sp_wizard_CreateASOReport'

/******************************************************************
  Determine which reports to create
*******************************************************************/

BEGIN TRY
BEGIN TRANSACTION


IF (@varDivisions IS NULL AND @varPegs IS NULL)
BEGIN
	SET @varJobClientName = LEFT(@varJobClientName, 27)
	
	IF (@bitCreateDetailReport = 1)
		EXEC sp_auto_CreateASODetailReport 
			@intEmployerID,	
			@varJobClientName, 
			@varReportClientName,
			@varPolicy,
			@varBenefitType,
			@varPayGroup,
			@varFilePassword,
			-1,
			@intPeriodFrequency,
			NULL
	
	IF (@bitCreateSummaryReport = 1)
		EXEC sp_auto_CreateASOFundingReport 
			@intEmployerID,	
			@varJobClientName, 
			@varReportClientName,
			@varPolicy,
			@varBenefitType,
			@varPayGroup,
			@varFilePassword,
			-1,
			@intPeriodFrequency,
			NULL		
END
ELSE IF (@varDivisions IS NOT NULL)
BEGIN
	SET @varJobClientName = LEFT(@varJobClientName, 22)

	IF (@bitCreateDetailReport = 1)	
		EXEC sp_auto_CreateASODetailDivReport
			@intEmployerID,	
			@varJobClientName, 
			@varReportClientName,
			@varPolicy,
			@varBenefitType,
			@varPayGroup,
			@varDivisions,
			@varFilePassword,
			-1,
			@intPeriodFrequency,
			NULL
	
	IF (@bitCreateSummaryReport = 1)
		EXEC sp_auto_CreateASOFundingDivReport
			@intEmployerID,	
			@varJobClientName, 
			@varReportClientName,
			@varPolicy,
			@varBenefitType,
			@varPayGroup,	
			@varDivisions,		
			@varFilePassword,
			-1,
			@intPeriodFrequency,
			NULL
END
ELSE IF (@varPegs IS NOT NULL)
BEGIN
	SET @varJobClientName = LEFT(@varJobClientName, 21)

	EXEC sp_auto_CreateASOPEGSummaryReport
		@intEmployerID,	
		@varJobClientName, 
		@varReportClientName,
		@varPolicy,
		@varBenefitType,
		@varPayGroup,	
		@varPegs,		
		@varFilePassword,
		-1,
		@intPeriodFrequency,
		NULL	
END

COMMIT TRANSACTION
END TRY
BEGIN CATCH

IF (@@TRANCOUNT>0) ROLLBACK TRANSACTION

--Get the SP Name from the SysObjects Table
SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID

-- Store the Error Message in the var
SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

--This will Raise the Error with the SP Name :: Error Message Set Above
SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

RAISERROR(@varMessage, 16, 1)

END CATCH;

GO

EXEC	dba.StageToDBO

GO