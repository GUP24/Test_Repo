CREATE PROCEDURE stage.sp_JobLogic_SI_DE01
(
	@intClientID int,
	@intJobID int,
	@intSystemID int,
	@intJobRunLogID int,
	@intTestMode int,
	@intAuditMode int,
	@intTrackChanges int
)

AS

/*************************************************************************
Purpose :	Job Logic for the SI Reporting DE01
Inputs	:	
Returns	:	None
Created	:	07/31/2013
History	:	

*************************************************************************/
DECLARE	@varMessage varchar(255)
DECLARE	@varSPName varchar(50) = 'sp_JobLogic_SI_DE01'
DECLARE @varLogMsg varchar(255)

DECLARE @vcRegValue varchar(255)

BEGIN TRY

/*************************************************************************
 Data Mapping
*************************************************************************/
SET @varLogMsg = 'Data Mapping'

INSERT INTO DataIOGeneric_5
	([mapJobID]
	,[mapJobRunLogID]
	,[mapDirectionFlag]
	,[mapSystemID]
	,[mapClientID]
	,[mapRecordType]
	,[mapActionCode]
	,[mapErrorCode]
	
	,[KeyField1]
	,[KeyField2]
	,[KeyField3]
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field4]
	,[Field5]
	,[Field6]
	,[Field7]
	,[Field8]
	,[Field9]
	,[Field10]
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
)
SELECT DISTINCT  @intJobID							-- [mapJobID]
	,@intJobRunLogID								-- [mapJobRunLogID]
	,0												-- [mapDirectionFlag]
	,1												-- [mapSystemID]
	,@intClientID									-- [mapClientID]
	,'DTL'											-- [mapRecordType]
	,NULL											-- [mapActionCode]
	,NULL											-- [mapErrorCode]
	
	,mapSiReportConfigID							-- KeyField1
	,mapSiReportConfigID							-- KeyField2
	,mapSiReportConfigID							-- KeyField3
	
	,mapSiReportConfigID	
	,BASReportID
	,UserID
	,SSNDisplay
	,ProductType
	,ReportType
	,Takeovers	
	,RIGHT(REPLICATE('0', 8) + Policy, 8) 	
	,DivisionFilter
	,PayGroupFilter	
	,ReportLocationFilter
	,PegChoiceFilter
	,ReportGroupFilter
	,CASE WHEN GroupByClaimStatus = 1 THEN 'Claim Status' ELSE 'Claimant Name' END
	,NoteCodeFilter
	,LastName + ', ' + FirstName
	,EmailAddress
	,PhoneNumber
	,ClaimsOffice	
	,PaylistReportType	
	,rr.mapSiReportRecipientID	
FROM mapSiReportConfig rc
	LEFT JOIN mapSiReportRecipient rr
		ON rc.mapSiReportRecipientID = rr.mapSiReportRecipientID
WHERE rc.Adhoc = 0

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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
