CREATE PROCEDURE stage.sp_br_Delete_Duplicate_Pending_Coverage_Records
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will remove all duplicated records from
			the PendingPersCoverageCampus. It only retain the records
			with the highest datachange date

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		06/13/2003

History:	Hung Bui		06/13/2003		Created

Notes:		

Sample:

exec 	sp_br_Delete_Duplicate_Pending_Coverage_Records EmployersID, JobID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/******************************************************************
		Create a temp table holding PersonsID, ProductsID, and 
		DataChangeDate
*******************************************************************/
create table #tmp
      (
      PersonsID			int,
      ProductsID		int,
      DataChangeDate	datetime
      )


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		Populate #tmp table
*******************************************************************/
INSERT	INTO #tmp
SELECT	[PersonsID],
		[ProductsID],
		MAX([DataChangeDate])
FROM	PendingPersCoverageCampus
WHERE	[mapEmployersID] = @intEmployersID
AND		[mapJobsID] = @intJobsID
GROUP BY
		[PersonsID],
		[ProductsID]
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Remove all records from PendingPersCoverageCampus table
		except those matching criteria stored in the temp table
*******************************************************************/
DELETE	PPC
FROM	#tmp AS T
		RIGHT JOIN PendingPersCoverageCampus AS PPC
			ON 	PPC.[PersonsID] 		= T.[PersonsID]
			AND PPC.[ProductsID] 		= T.[ProductsID]
			AND	PPC.[DataChangeDate]	= T.[DataChangeDate]
WHERE	PPC.[mapEmployersID] = @intEmployersID
AND		PPC.[mapJobsID] = @intJobsID
AND		T.[PersonsID] IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


DROP TABLE #tmp


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Creating the temp table.'
			WHEN 2 THEN 'Error There was a Problem Populating the temp table.'
			WHEN 3 THEN 'Error There was a Problem Deleting records from PendingPersCoverageCampus table.'
			WHEN 4 THEN 'Error There was a Problem Dropping the temp table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
