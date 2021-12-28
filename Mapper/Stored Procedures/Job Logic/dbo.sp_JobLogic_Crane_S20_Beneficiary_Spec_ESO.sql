CREATE PROCEDURE stage.sp_JobLogic_Crane_S20_Beneficiary_Spec_ESO
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Payroll feed
			from Campus to Pitney Bowes

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala					05/05/2008		TD #2963 (BAEDI)

History:	
			

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 107
SET		@intJobsID 			= 1196
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Crane_S20_Beneficiary_Spec_ESO]		@intEmployersID, 
														@intJobsID,
														@intLogLoadID,
														@intTestMode,
														@intAuditMode,
														@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 107
	SET		@intJobsID 			= 1196
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Crane_S20_Beneficiary_Spec_ESO'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/
SET @varLogMsg = 'Add Deduction Amount for EE Life'


/*************************************************************************
	People who do not have a beneficiary listed
*************************************************************************/

SET @varLogMsg = 'no beneficiary listed'

UPDATE	DO
SET		[ActionFlag] = 'A'
FROM 	DataOutPitneyBowesS10ESO DO
		LEFT JOIN Dependents50 AS D
			ON 	DO.[mapJobsID]				=	D.[mapJobsID]
			AND	DO.[PersonsID]				=	D.[PersonsID]
			AND	D.[IsBeneficiary] in (1,3)
WHERE	DO.[mapJobsID] = @intJobsID
AND		D.PersonsID is null

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Error out people who have a beneficiary listed
*************************************************************************/

SET @varLogMsg = 'beneficiary listed '

UPDATE	DO
SET		[ErrorFlag] = '10'
FROM 	DataOutPitneyBowesS10ESO DO
		INNER JOIN PersonCoverage50 PC 
			ON 	DO.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD 
			ON 	PC.ProductsID=PROD.ProductsID
			AND PROD.EmployerKey in ('7','8','11','13','14','15','49','75')
		INNER JOIN camOptions OPT 
			ON 	PC.ProductsID = OPT.ProductsID
			AND PC.OptionsID = OPT.OptionsID 
			AND OPT.OptOutFlag=0
		INNER JOIN Dependents50 D 
			ON 	DO.PersonsID	=	D.PersonsID
			AND D.IsBeneficiary IN (1,3)
		INNER JOIN BeneficiaryCoveragePercents50 bp 
			ON 	BP.PersonsID	=	D.Personsid
			AND BP.DependentsID = 	D.Dependentsid
			AND BP.Productsid 	= 	PC.ProductsID
			AND BP.IsPrimary = 0
WHERE DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	People who have a beneficiary listed but no allocation is given
*************************************************************************/

SET @varLogMsg = 'beneficiary listed but no allocation is given'

UPDATE	DO
SET		[ActionFlag] = 'B'
FROM 	DataOutPitneyBowesS10ESO DO
		INNER JOIN PersonCoverage50 PC 
			ON 	DO.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD 
			ON 	PC.ProductsID=PROD.ProductsID
			AND PROD.EmployerKey in ('7','8','11','13','14','15','49','75')
		INNER JOIN camOptions OPT 
			ON 	PC.ProductsID = OPT.ProductsID
			AND PC.OptionsID = OPT.OptionsID 
			AND OPT.OptOutFlag=0
		INNER JOIN Dependents50 D 
			ON 	DO.PersonsID	=	D.PersonsID
			AND D.IsBeneficiary IN (1,3)
		LEFT JOIN BeneficiaryCoveragePercents50 bp 
			ON 	BP.PersonsID	=	D.Personsid
			AND BP.DependentsID = 	D.Dependentsid
			AND BP.Productsid 	= 	PC.ProductsID
			AND BP.IsPrimary = 0
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[ActionFlag] IS NULL
AND DO.[ErrorFlag] IS NULL
AND BP.PersonsID IS NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	People who have a beneficiary listed but with allocation but
	allocation not adding up to 100%
*************************************************************************/

SET @varLogMsg = 'beneficiary listed but allocation not 100 percent'

CREATE TABLE #tmpBeneficiary
 (PersonsID int, ProductsID varchar(10))
 

INSERT INTO #tmpBeneficiary
SELECT DO.PersonsID, PROD.EmployerKey
FROM 	DataOutPitneyBowesS10ESO DO
		INNER JOIN PersonCoverage50 PC 
			ON 	DO.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD 
			ON 	PC.ProductsID=PROD.ProductsID
			AND PROD.EmployerKey in ('7','8','11','13','14','15','49','75')
		INNER JOIN camOptions OPT 
			ON 	PC.ProductsID = OPT.ProductsID
			AND PC.OptionsID = OPT.OptionsID 
			AND OPT.OptOutFlag=0
		INNER JOIN BeneficiaryCoveragePercents50 bp 
			ON 	BP.PersonsID	=	DO.Personsid
			AND BP.Productsid 	= 	PC.ProductsID
			AND BP.IsPrimary = 0
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[ActionFlag] IS NULL
GROUP BY DO.PersonsID, PROD.EmployerKey
HAVING SUM(Percentage) <> 100

UPDATE	DO
SET		[ActionFlag] = 'C'
FROM 	DataOutPitneyBowesS10ESO DO
		INNER JOIN #tmpBeneficiary tmp 
			ON 	tmp.PersonsID	=	DO.Personsid
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[ActionFlag] IS NULL

DROP TABLE #tmpBeneficiary

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
				

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'EE_SSN', '-', NULL
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPitneyBowesS10ESO', 'BirthDate',					999, 	0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
