create procedure stage.sp_CustomTrackChange_Standard_BenefitFocusMM_V02
(
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)

AS

/******************************************************************
Purpose :	This Proc will run custom track change  logic for 
			BenefitFocus-MercerMarketplace V02 jobs
Returns :   None
Authors :	Jeremy Gannaway		10/16/2013
History :	Jeremy Gannaway		03/12/2014		QC# 190066
			-Modified to handle new fields in file format
Notes	:

DECLARE @intClientID		int = 30000
DECLARE @intJobID			int = 3146
DECLARE @intJobRunLogID		int = -1
DECLARE @intTestMode		int = 0
DECLARE @intAuditMode		int = 0
DECLARE @intTrackChanges	int = 1

EXEC sp_CustomTrackChange_Standard_BenefitFocusMM_V02 @intClientID, 
														@intJobID, 
														@intJobRunLogID,
														@intTestMode,
														@intAuditMode,
														@intTrackChanges

*******************************************************************/

DECLARE @varMessage				varchar(2000)
DECLARE @varSPName				varchar(100)
DECLARE @varLogMsg				varchar(255)

SET NOCOUNT ON
BEGIN TRY

SET @varSPName = 'sp_CustomTrackChange_Standard_BenefitFocusMM_V02'

IF (@intTrackChanges=1)
BEGIN
	/***************************************************************************
	 Populate OUT records for SSN Changes
	****************************************************************************/
	SET @varLogMsg = 'Populate OUT records for SSN Changes'
	
	INSERT INTO DataIOGenericBenefitFocus 
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapRecordType
		,mapActionCode
		,mapErrorCode
		,KeyField1
		,KeyField2
		,KeyField3
		
		,Field1
		,Field2
		,Field3
		,Field4
		,Field5
		,Field6
		,Field7
		,Field8
		,Field9
		,Field10
		,Field11
		,Field12
		,Field13
		,Field14
		,Field15
		,Field16
		,Field17
		,Field18
	)
	SELECT 
		 D.mapJobID														-- mapJobID
		,D.mapJobRunLogID												-- mapJobRunLogID
		,D.mapDirectionFlag												-- mapDirectionFlag
		,D.mapSystemID													-- mapSystemID
		,D.mapClientID													-- mapClientID
		,'OUT'															-- mapRecordType
		,D.mapActionCode												-- mapActionCode
		,D.mapErrorCode													-- mapErrorCode	
		,'OUT'															-- KeyField1
		,D.KeyField2													-- KeyField2
		,D.KeyField3													-- KeyField3
		
		,D.Field1																		-- Employee SSN
		,AD.Field1																		-- Previous SSN
		,D.Field3																		-- Employee Last Name
		,CASE WHEN ISNULL(D.Field3, '') <> ISNULL(AD.Field3, '') THEN AD.Field3 END		-- Last Name Previous
		,D.Field5																		-- Employee First Name
		,CASE WHEN ISNULL(D.Field6, '') <> ISNULL(AD.Field6, '') THEN D.Field6 END		-- Employee Birth Date
		,CASE WHEN ISNULL(D.Field7, '') <> ISNULL(AD.Field7, '') THEN D.Field7 END		-- Employment Status
		,CASE WHEN ISNULL(D.Field8, '') <> ISNULL(AD.Field8, '') THEN D.Field8 END		-- Pay Periods
		,CASE WHEN ISNULL(D.Field9, '') <> ISNULL(AD.Field9, '') THEN D.Field9 END		-- HireDate
		,CASE WHEN ISNULL(D.Field10, '') <> ISNULL(AD.Field10, '') THEN D.Field10 END	-- TerminationDate
		,CASE WHEN ISNULL(D.Field11, '') <> ISNULL(AD.Field11, '') THEN D.Field11 END	-- Address
		,CASE WHEN ISNULL(D.Field12, '') <> ISNULL(AD.Field12, '') THEN D.Field12 END	-- Address 2
		,CASE WHEN ISNULL(D.Field13, '') <> ISNULL(AD.Field13, '') THEN D.Field13 END	-- City
		,CASE WHEN ISNULL(D.Field14, '') <> ISNULL(AD.Field14, '') THEN D.Field14 END	-- State
		,CASE WHEN ISNULL(D.Field15, '') <> ISNULL(AD.Field15, '') THEN D.Field15 END	-- Zip
		,CASE WHEN ISNULL(D.Field16, '') <> ISNULL(AD.Field16, '') THEN D.Field16 END	-- Home Phone
		,CASE WHEN ISNULL(D.Field17, '') <> ISNULL(AD.Field17, '') THEN D.Field17 END	-- Work State
		,'New SSN'																		-- Change Type
	FROM DataIOGenericBenefitFocus D
		INNER JOIN ArchiveDataIOGenericBenefitFocus AD
			ON D.mapJobID = AD.mapJobID
			AND D.Field3 = AD.Field3
			AND D.Field5 = AD.Field5
			AND D.Field6 = AD.Field6
			AND AD.mapRecordType = 'D'
	WHERE D.mapJobID = @intJobID
		AND D.mapActionCode = 'N'		
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	/***************************************************************************
	 Populate OUT records for Non-SSN Changes
	****************************************************************************/
	SET @varLogMsg = 'Populate OUT records for Non-SSN Changes'	
	
	INSERT INTO DataIOGenericBenefitFocus 
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapRecordType
		,mapActionCode
		,mapErrorCode
		,KeyField1
		,KeyField2
		,KeyField3
		
		,Field1
		,Field2
		,Field3
		,Field4
		,Field5
		,Field6
		,Field7
		,Field8
		,Field9
		,Field10
		,Field11
		,Field12
		,Field13
		,Field14
		,Field15
		,Field16
		,Field17
		,Field18
	)
	SELECT 
		 D.mapJobID														-- mapJobID
		,D.mapJobRunLogID												-- mapJobRunLogID
		,D.mapDirectionFlag												-- mapDirectionFlag
		,D.mapSystemID													-- mapSystemID
		,D.mapClientID													-- mapClientID
		,'OUT'															-- mapRecordType
		,D.mapActionCode												-- mapActionCode
		,D.mapErrorCode													-- mapErrorCode	
		,'OUT'															-- KeyField1
		,D.KeyField2													-- KeyField2
		,D.KeyField3													-- KeyField3
		
		,D.Field1																		-- Employee SSN
		,NULL																			-- Previous SSN
		,D.Field3																		-- Employee Last Name
		,CASE WHEN ISNULL(D.Field3, '') <> ISNULL(AD.Field3, '') THEN AD.Field3 END		-- Last Name Previous
		,D.Field5																		-- Employee First Name
		,CASE WHEN ISNULL(D.Field6, '') <> ISNULL(AD.Field6, '') THEN D.Field6 END		-- Employee Birth Date
		,CASE WHEN ISNULL(D.Field7, '') <> ISNULL(AD.Field7, '') THEN D.Field7 END		-- Employment Status
		,CASE WHEN ISNULL(D.Field8, '') <> ISNULL(AD.Field8, '') THEN D.Field8 END		-- Pay Periods
		,CASE WHEN ISNULL(D.Field9, '') <> ISNULL(AD.Field9, '') THEN D.Field9 END		-- HireDate
		,CASE WHEN ISNULL(D.Field10, '') <> ISNULL(AD.Field10, '') THEN D.Field10 END	-- TerminationDate
		,CASE WHEN ISNULL(D.Field11, '') <> ISNULL(AD.Field11, '') THEN D.Field11 END	-- Address
		,CASE WHEN ISNULL(D.Field12, '') <> ISNULL(AD.Field12, '') THEN D.Field12 END	-- Address 2
		,CASE WHEN ISNULL(D.Field13, '') <> ISNULL(AD.Field13, '') THEN D.Field13 END	-- City
		,CASE WHEN ISNULL(D.Field14, '') <> ISNULL(AD.Field14, '') THEN D.Field14 END	-- State
		,CASE WHEN ISNULL(D.Field15, '') <> ISNULL(AD.Field15, '') THEN D.Field15 END	-- Zip
		,CASE WHEN ISNULL(D.Field16, '') <> ISNULL(AD.Field16, '') THEN D.Field16 END	-- Home Phone
		,CASE WHEN ISNULL(D.Field17, '') <> ISNULL(AD.Field17, '') THEN D.Field17 END	-- Work State
		,'Change'																		-- Change Type
	FROM DataIOGenericBenefitFocus D
		INNER JOIN ArchiveDataIOGenericBenefitFocus AD
			ON D.mapJobID = AD.mapJobID
			AND D.KeyField1 = AD.KeyField1
			AND D.KeyField2 = AD.KeyField2
			AND D.KeyField3 = AD.KeyField3
			AND AD.mapRecordType = 'D'
	WHERE D.mapJobID = @intJobID
		AND D.mapActionCode = 'C'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
END

END TRY
BEGIN CATCH
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SET @varMessage = 'Error Number is:' + Cast(ERROR_NUMBER() as varchar)
	SET @varMessage = @varMessage + ';Error Message is: ' + ERROR_MESSAGE()
	SET @varMessage = @varMessage + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	 Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)
END CATCH;

go
dba.stagetodbo
go
