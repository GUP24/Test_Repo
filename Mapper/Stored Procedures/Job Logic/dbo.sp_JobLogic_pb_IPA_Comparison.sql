CREATE PROCEDURE [STAGE].[sp_JobLogic_pb_IPA_Comparison]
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
Purpose :	This Proc will run Job specific logic for the 
			IPA to Plane.Biz Comparison

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		02/07/2009	TD #3403 (BAEDI)

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 10013
SET		@intJobsID 			= 1299
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_pb_IPA_Comparison]	@intEmployersID, 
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

	SET 	@intEmployersID		= 10013
	SET		@intJobsID 			= 1299
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_pb_IPA_Comparison'


/*************************************************************************
	Load DataOutpbIPACompare from Plane.Biz
*************************************************************************/

SET @varLogMsg = 'Load DataOutpbIPACompare from Plane.Biz'

DELETE FROM DataOutpbIPACompare


INSERT INTO DataOutpbIPACompare
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	GUID,
	SSN,
	EmployeeNumber,
	LastName,
	FirstName,
	ProductName,
	PlaneBizDeductionAmount,
	UpdateDate,
	EmployerID,
	PersonID,
	BenefitTypeID
)
SELECT 
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	E.GUID,
	--'5CBF5E34-7F1B-4BEC-9DB4-D4CE78554E32',  -- Test file line
	REPLACE(P.SSN,'-',''),
	P.EmployeeNumber,
	P.LName,
	P.FName,
	bt.BenefitTypeDesc,
	SUM((si.[PreTaxPersonAnnualAmount] + si.[AfterTaxPersonAnnualAmount] + si.[EmployerAnnualAmount]))  as PlaneBizDeductionAmount,
	max(si.[DataChangeDate]) as DataChangeDate,
	P.EmployerID,
	P.PersonID,
	bt.BenefitTypeID
FROM pbEmployer e
	INNER JOIN pbPerson p
		ON p.EmployerID = e.EmployerID
	INNER JOIN pbSelectionItem si
		ON si.PersonID= p.PersonID
	INNER JOIN pbUPCBenefitType bt
		ON bt.BenefitTypeID = si.BenefitTypeID
WHERE
	bt.BenefitTypeID in (1,3,16,17,18,19,20,21,22,24,36)
GROUP BY
	E.GUID,
	P.SSN,
	P.EmployeeNumber,
	P.LName,
	P.FName,
	bt.BenefitTypeDesc,
	P.EmployerID,
	P.PersonID,
	bt.BenefitTypeID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
BUSINESS RULE
*************************************************************************/

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutpbIPACompare', 'UpdateDate', 101


UPDATE	DO
SET 	PlaneBizDeductionAmount = REPLACE(PlaneBizDeductionAmount,'.','')
FROM 	DataOutpbIPACompare DO
WHERE	DO.[mapJobsID] = @intJobsID



/*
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

*/
/*************************************************************************
	Populate ArchiveDataOutpbIPACompare with data from inbound Generic Table
*************************************************************************/

SET @varLogMsg = 'Load ArchiveDataOutpbIPACompare from IPA File'

DELETE FROM ArchiveDataOutpbIPACompare


INSERT INTO ArchiveDataOutpbIPACompare
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordID,
	GUID,
	SSN,
	EmployeeNumber,
	LastName,
	FirstName,
	ProductName,
	PlaneBizDeductionAmount,
	IPADeductionAmount,
	UpdateDate
)
SELECT
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordID,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9

FROM	DataInpbGeneric
WHERE	mapJobsID = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
/*************************************************************************
	Track Changes Between DataOutpbIPACompare (Plane.Biz) and ArchiveDataOutpbIPACompare (IPA File)
*************************************************************************/
SET @varLogMsg = 'Track Changes Between DataOutpbIPACompare (Plane.Biz) and ArchiveDataOutpbIPACompare (IPA File)'

EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= 	' AND A.[ProductName] = B.[ProductName] ', 
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0,
									@varMapperID = 'SSN'
									
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR										
									
									


/*************************************************************************
	Track Changes Between Deduction Amounts
*************************************************************************/
SET @varLogMsg = 'Track Changes Between Deduction Amounts'

UPDATE	DO
SET		ActionFlag = 'C',
		IPADeductionAmount = ADO.IPADeductionAmount
FROM	DataOutpbIPACompare DO
		INNER JOIN ArchiveDataOutpbIPACompare ADO
			ON DO.SSN = ADO.SSN
			AND DO.ProductName = ADO.ProductName
			AND	CAST(DO.PlaneBizDeductionAmount as money) != CAST(ADO.IPADeductionAmount as money)
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			


/*************************************************************************
	Error Out Deduction Amounts of zero from Plane.Biz
*************************************************************************/
SET @varLogMsg = 'Error Out Deduction Amounts of zero from Plane.Biz'

UPDATE	DO
SET		ErrorFlag = '1'
FROM 	DataOutpbIPACompare	DO
WHERE 	DO.mapJobsID = @intJobsID
AND		CAST(DO.[PlaneBizDeductionAmount] as int) = 0	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
	
	
IF(@intTestMode = 0)
BEGIN


	/*************************************************************************
		Archive data into History tables for future refernce
	*************************************************************************/

	-- IPA History	
	INSERT INTO ArchiveDataOutpbIPACompareIPAHistory
	SELECT * FROM ArchiveDataOutpbIPACompare
	
	-- Plane.Biz History
	INSERT INTO ArchiveDataOutpbIPAComparePlaneBizHistory
	SELECT * FROM DataOutpbIPACompare	


END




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

GO

