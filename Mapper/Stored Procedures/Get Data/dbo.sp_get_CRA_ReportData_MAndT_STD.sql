create PROCEDURE stage.sp_get_CRA_ReportData_MAndT_STD
(
	@intJobID int,
	@intClientID int
)

AS

/*************************************************************************
Purpose :	Returns STD data for the M&T STD Report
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
	,ISNULL(Data.Field4,'') as "Division"
	,ISNULL(Data.Field5,'') as "Status Reason"
	,ISNULL(Data.Field6,'') as "Eligibility Group"
	,ISNULL(Data.Field7,'') as "Choice"
	,ISNULL(Data.Field8,'') as "Disability Date"
	,ISNULL(Data.Field9,'') as "Benefit Begin Date"
	,ISNULL(Data.Field10,'') as "Approved-Thru Date"
	,ISNULL(Data.Field11,'') as "Full Time RTW Date"
	,ISNULL(Data.Field12,'') as "Work Related"
	,ISNULL(Data.Field13,'') as "Work Type"
	,ISNULL(Data.Field14,'') as "Current Status"
	,ISNULL(Data.Field15,'') as "Date of Birth"
	,ISNULL(Data.Field16,'') as "Date Last Worked"
	,ISNULL(Data.Field17,'') as "Claim Received Date"
	,ISNULL(Data.Field18,'') as "Zip"
	,ISNULL(Data.Field19,'') as "Run Date"
	,ISNULL(Data.Field21,'') as "Change Indicator"

	,ISNULL(ChangeCodes.Field4,'') as "Division ChangeCode"
	,ISNULL(ChangeCodes.Field5,'') as "Status Reason ChangeCode"
	,ISNULL(ChangeCodes.Field6,'') as "Eligibility Group ChangeCode"
	,ISNULL(ChangeCodes.Field7,'') as "Choice ChangeCode"
	,ISNULL(ChangeCodes.Field8,'') as "Disability Date ChangeCode"
	,ISNULL(ChangeCodes.Field9,'') as "Benefit Begin Date ChangeCode"
	,ISNULL(ChangeCodes.Field10,'') as "Approved-Thru Date ChangeCode"
	,ISNULL(ChangeCodes.Field11,'') as "Full Time RTW Date ChangeCode"
	,ISNULL(ChangeCodes.Field12,'') as "Work Related ChangeCode"
	,ISNULL(ChangeCodes.Field13,'') as "Work Type ChangeCode"
	,ISNULL(ChangeCodes.Field14,'') as "Current Status ChangeCode"
	,ISNULL(ChangeCodes.Field15,'') as "Date of Birth ChangeCode"
	,ISNULL(ChangeCodes.Field16,'') as "Date Last Worked ChangeCode"
	,ISNULL(ChangeCodes.Field17,'') as "Claim Received Date ChangeCode"
	,ISNULL(ChangeCodes.Field18,'') as "Zip ChangeCode"	

FROM DataIOGeneric Data
	LEFT JOIN DataIOGeneric ChangeCodes
		ON Data.mapJobID = ChangeCodes.mapJobID
		AND Data.KeyField1 = ChangeCodes.KeyField1
		AND Data.KeyField2 = ChangeCodes.KeyField2
		AND ChangeCodes.KeyField3 = 'STDC'
WHERE Data.mapJobID = @intJobID
	AND Data.mapRecordType = 'STD'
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
