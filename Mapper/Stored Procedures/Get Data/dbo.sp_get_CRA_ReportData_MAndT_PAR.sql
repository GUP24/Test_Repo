create PROCEDURE stage.sp_get_CRA_ReportData_MAndT_PAR
(
	@intJobID int,
	@intClientID int
)

AS

/*************************************************************************
Purpose :	Returns PAR data for the M&T PAR Report
Inputs	:	
Returns	:	
Created	:	10/22/2015 - LSH
History	:	

*************************************************************************/
DECLARE	@varMessage	VARCHAR(255)
DECLARE	@varSPName	VARCHAR(50)
DECLARE @vcRegValue VARCHAR(255)

BEGIN TRY
BEGIN TRAN

/******************************************************************
  Return Data
*******************************************************************/
SELECT
	 ISNULL(Data.mapActionCode,'') as RowChangeCode
	,ISNULL(Data.Field1,'') as "Claimant Name"
	,ISNULL(Data.Field2,'') as "Claim Number"
	,ISNULL(Data.Field3,'') as "SSN"
	,ISNULL(Data.Field4,'') as "Status Reason"
	,ISNULL(Data.Field5,'') as "Current Status"
	,ISNULL(Data.Field6,'') as "Delivery Date"
	,ISNULL(Data.Field7,'') as "Parental Leave Begin Date"
	,ISNULL(Data.Field8,'') as "Parental Leave End Date"
	,ISNULL(Data.Field9,'') as "Full Time RTW Date"
	,ISNULL(Data.Field10,'') as "Date Last Worked"
	,ISNULL(Data.Field11,'') as "Type of Leave"
	,ISNULL(Data.Field12,'') as "Adoption"
	,ISNULL(Data.Field13,'') as "Approved-Thru Date"
	,ISNULL(Data.Field14,'') as "Has Approved-Thru Date Changed"
	,ISNULL(Data.Field15,'') as "Run Date"
	,ISNULL(Data.Field17,'') as "Change Indicator"

	,ISNULL(ChangeCodes.Field4,'') as "Status Reason ChangeCode"
	,ISNULL(ChangeCodes.Field5,'') as "Current Status ChangeCode"
	,ISNULL(ChangeCodes.Field6,'') as "Delivery Date ChangeCode"
	,ISNULL(ChangeCodes.Field7,'') as "Parental Leave Begin Date ChangeCode"
	,ISNULL(ChangeCodes.Field8,'') as "Parental Leave End Date ChangeCode"
	,ISNULL(ChangeCodes.Field9,'') as "Full Time RTW Date ChangeCode"
	,ISNULL(ChangeCodes.Field10,'') as "Date Last Worked ChangeCode"
	,ISNULL(ChangeCodes.Field11,'') as "Type of Leave ChangeCode"
	,ISNULL(ChangeCodes.Field12,'') as "Adoption ChangeCode"
	,ISNULL(ChangeCodes.Field13,'') as "Approved-Thru Date ChangeCode"
	,ISNULL(ChangeCodes.Field14,'') as "Has Approved-Thru Date Changed ChangeCode"

FROM DataIOGeneric Data
	LEFT JOIN DataIOGeneric ChangeCodes
		ON Data.mapJobID = ChangeCodes.mapJobID
		AND Data.KeyField1 = ChangeCodes.KeyField1
		AND Data.KeyField2 = ChangeCodes.KeyField2
		AND ChangeCodes.KeyField3 = 'PARC'
WHERE Data.mapJobID = @intJobID
	AND Data.mapRecordType = 'PAR'
	AND Data.mapErrorCode is null
ORDER BY Data.Field1

COMMIT TRAN
END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)
	
	IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

END CATCH;

go
dba.stagetodbo
go
