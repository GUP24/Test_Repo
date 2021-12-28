CREATE PROCEDURE stage.sp_br_Clean834DataOut_65
						(
						@intJobsID 			int
						)

AS


/******************************************************************
Purpose :	This Proc will Clear all data from the DataOut834 Tables


Inputs  :  	@intJobsID
		
Returns :  	None

Authors	:	Richard W Collins		02/28/2005

History:	Richard W Collins		02/28/2005		Created
			
			Richard W Collins		07/07/2005		Modified
			Altered to delete data for all jobs that are not currently running 
			(excluding the one we're currently on - we WANT to delete these).

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varSQL					varchar(8000)
DECLARE	@varTableName			varchar(500)
DECLARE	@intMapFileFormatsID	int

DECLARE @intBaseTranCount		int

/*
	DECLARE 	@intJobsID			int
	DECLARE		@intTestMode		int
	DECLARE		@intPrintSQLOnly	int
	
	SET			@intJobsID			=	xx
	SET			@intPrintSQLOnly	= 	1

*/


-- Create a table to hold the mapJobsID that are 
-- now running (will include current job).
CREATE TABLE #ActiveJobs (mapJobsID int)

INSERT INTO #ActiveJobs
	select mapJobsID from mapJobsQueue
	where status = 5


-- Delete Data from DataOut834 tables for all jobs 
-- (including the current one), but NOT for any other
-- running now.
DELETE 	DO 
FROM	DataOut834ACT DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834AK1 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834AK2 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834AK3 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834AK4 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834AK5 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834AK9 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834AMT DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834BGN DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834COB DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834DMG DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834DSB DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834DTP DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834GE DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834GS DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834HD DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834HLH DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834ICM DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834IDC DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834IEA DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834INS DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834ISA DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834LUI DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834LX DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834N1 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834N3 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834N4 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834NM1 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834PER DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834PLA DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834REF DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834SE DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834ST DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOut834TA1 DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

-- Drop the Temp Table
DROP TABLE #ActiveJobs


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'There was an error Deleting data from the DataOut834XXX Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
