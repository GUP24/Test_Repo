CREATE PROCEDURE stage.sp_br_CensusLoad_UpdateDepOrder
						(
						@intJobsID 		int
						)

AS

/******************************************************************
Purpose :	This Proc will set the Dependent Order for a Census BAFF Load

Inputs  :  	@intJobsID
		
Returns :  	None

Authors	:	Richard W Collins 	TD #2506 (BAEDI) and ITG #62363

History:	

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTotal as int
DECLARE @intCur as int
DECLARE @varSSN as varchar(20)
DECLARE @varNextSSN as varchar(20)
DECLARE @intDependentsID as int
DECLARE @intDepCount as int

-- Update Spouse Dependent Order
UPDATE	D
SET		DependentOrder = 2
FROM	BAFFInDependents D
WHERE	D.[mapJobsID] = @intJobsID
AND		D.[DependentRelationID] = 2



-- Update Spouse Domestic Partner Dependent Order
UPDATE	D
SET		DependentOrder = 3
FROM	BAFFInDependents D
WHERE	D.[mapJobsID] = @intJobsID
AND		D.[DependentRelationID] = 8


CREATE TABLE #t
(
	RecordID int Identity(1,1),
	EmployeeSSN varchar(20),
	DependentsID int
)

INSERT 	INTO #t (EmployeeSSN, DependentsID)
SELECT 	D.EmployeeSSN, D.DependentsID
FROM 	BAFFInDependents D
WHERE	D.[mapJobsID] = @intJobsID
AND		D.[DependentRelationID]  not in (2,8)
ORDER BY
	EmployeeSSN ASC,
	DependentsID ASC





SET @intCur = 0
SET @varNextSSN = 'x'

SELECT	@intTotal = count(*)
FROM	#t

WHILE(@intCur < @intTotal)
BEGIN

	SET @intCur = @intCur + 1

	SELECT 	@varSSN = EmployeeSSN,
			@intDependentsID = DependentsID
	FROM	#t t
	WHERE	t.RecordID = @intCur
			
	SET @intDepCount = 0
	
	SET @varNextSSN = @varSSN

	WHILE(@varSSN = @varNextSSN AND @intCur <= @intTotal)
	BEGIN
		
		SET @intDepCount = @intDepCount + 1

		UPDATE	D
		SET		DependentOrder = 3 + @intDepCount
		FROM	BAFFInDependents D
				INNER JOIN #t t 
					ON	t.EmployeeSSN = D.EmployeeSSN
					AND t.DependentsID = D.DependentsID
					AND t.RecordID = @intCur
		WHERE	D.[mapJobsID] = @intJobsID
		AND		D.[EmployeeSSN] = @varSSN
		AND		D.[DependentsID] = @intDependentsID
		
		SELECT 	@varNextSSN = EmployeeSSN,
				@intDependentsID = DependentsID
		FROM	#t t
		WHERE	t.RecordID = @intCur + 1
		
		
		IF(ISNULL(@varSSN,'') = ISNULL(@varNextSSN,''))
		BEGIN
			SET @intCur = @intCur + 1
		END


	END

END

	
DROP TABLE #t


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
