CREATE PROCEDURE stage.sp_get_SI_AdHoc_Options_SortSelections
(
	@dtRunDate DateTime,
	@intReportID int
)
AS

/*************************************************************************
Purpose :	Returns All Available ReportIDs for a specified RunDate
Inputs	:	
Returns	:	None
Created	:	02/15/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT * FROM
(
	SELECT DISTINCT 
		RTRIM(cs.PayGroup) as PayGroup, 
		RTRIM(cs.DivisionNumber) as DivisionNumber, 
		RTRIM(cs.ProductEligibilityGroup) + ' ' + RTRIM(cs.Choice) as PegChoice, 
		RTRIM(cs.ReportGroupCode) as ReportGroupCode, 
		RTRIM(cs.ReportLocationCode) as ReportLocationCode
	FROM ociClaimSummary cs
	WHERE RunDate = @dtRunDate
		AND ReportID = @intReportID
	UNION
	SELECT 'All','All','All','All','All'
) x
ORDER BY CASE WHEN PayGroup = 'All' THEN 0 ELSE 1 END, PayGroup, DivisionNumber, PegChoice, ReportGroupCode, ReportLocationCode

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
