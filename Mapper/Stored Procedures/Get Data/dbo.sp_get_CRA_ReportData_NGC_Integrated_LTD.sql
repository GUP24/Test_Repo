CREATE PROCEDURE stage.sp_get_CRA_ReportData_NGC_Integrated_LTD
(
	@intJobID int,
	@intClientID int
)

AS

/*************************************************************************
Purpose :	Returns LTD data for the NGC Integrated STD/LTD Report
Inputs	:	
Returns	:	
Created	:	11/16/2014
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
	,ISNULL(Data.Field1,'') as "Claim Number"
	,ISNULL(Data.Field2,'') as "SSN"
	,ISNULL(Data.Field3,'') as "Last Name"
	,ISNULL(Data.Field4,'') as "First Name"
	,ISNULL(Data.Field5,'') as "Date of Hire"
	,ISNULL(Data.Field6,'') as "Policy Number"
	,ISNULL(Data.Field7,'') as "Division"
	,ISNULL(Data.Field8,'') as "Division - Name"
	,ISNULL(Data.Field9,'') as "Date Last Worked"
	,ISNULL(Data.Field10,'') as "Disability Date"
	,ISNULL(Data.Field11,'') as "Benefit Begin Date"
	,ISNULL(Data.Field12,'') as "Disability Benefit Specialist"
	,ISNULL(Data.Field13,'') as "Maximum Duration Date"
	,ISNULL(Data.Field14,'') as "Paid Through Date"
	,ISNULL(Data.Field15,'') as "Date Of Death"
	,ISNULL(Data.Field16,'') as "Current Status Date"
	,ISNULL(Data.Field17,'') as "Status"
	,ISNULL(Data.Field18,'') as "Status Reason"
	,ISNULL(Data.Field19,'') as "Work Related"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field20,0.00)) as "Monthly Salary"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field21,0.00)) as "Basic Benefit Amount"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field22,0.00)) as "Deductions"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field23,0.00)) as "SS Offset"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field24,0.00)) as "W/C Offset"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field25,0.00)) as "Total Offsets"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field26,0.00)) as "Claimant Check Amount"
	,CONVERT(NUMERIC(32,2), ISNULL(Data.Field27,0.00)) as "Total Paid to Date"
	,ISNULL(Data.Field28,'') as "Partial Indicator"
	,ISNULL(Data.Field29,'') as "Change Indicator"

	,ISNULL(ChangeCodes.Field9,'') as "Date Last Worked ChangeCode"
	,ISNULL(ChangeCodes.Field10,'') as "Disability Date ChangeCode"
	,ISNULL(ChangeCodes.Field11,'') as "Benefit Begin Date ChangeCode"
	,ISNULL(ChangeCodes.Field12,'') as "Disability Benefit Specialist ChangeCode"
	,ISNULL(ChangeCodes.Field13,'') as "Maximum Duration Date ChangeCode"	
	,ISNULL(ChangeCodes.Field17,'') as "Status ChangeCode"
	,ISNULL(ChangeCodes.Field18,'') as "Status Reason ChangeCode"
	,ISNULL(ChangeCodes.Field19,'') as "Work Related ChangeCode"
	,ISNULL(ChangeCodes.Field28,'') as "Partial Indicator ChangeCode"

FROM DataIOGenericBAS Data
	LEFT JOIN DataIOGenericBAS ChangeCodes
		ON Data.mapJobID = ChangeCodes.mapJobID
		AND Data.KeyField1 = ChangeCodes.KeyField1
		AND Data.KeyField2 = ChangeCodes.KeyField2
		AND ChangeCodes.KeyField3 = 'LTDC'
WHERE Data.mapJobID = @intJobID
	AND Data.mapRecordType = 'LTD'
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
