create procedure stage.sp_auto_Delete834Out
								(
								@intEmployersID as int,
								@intJobsID		as int
								)


AS


/******************************************************************
Purpose :	This Proc will create a template for an 834

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varEmp				varchar(255)
DECLARE	@intCurrentServer	int
DECLARE	@varTemp			varchar(50)
DECLARE	@intFTPID			int

--Delete the Job Clause Relation
DELETE
FROM	mapDMTableClause
WHERE	mapJobsID = @intJobsID

--Delete the DM Table
DELETE
FROM	mapJobsDMTable
WHERE	mapJobsID = @intJobsID

--Delete the Loop and Segments
DELETE
FROM	mapJobsSegment
WHERE	mapJobsID = @intJobsID

DELETE
FROM	mapJobsLoop
WHERE	mapJobsID=  @intJobsID

--Delete the Job Reg
DELETE
FROM	mapJobsRegistry
WHERE	mapJobsID=  @intJobsID

--Delete the Process Order
DELETE
FROM	mapProcessOrder
WHERE	mapJobsID=  @intJobsID

--Delete the mapBusiness Rules
DELETE
FROM	mapBusinessRules
WHERE	mapJobsID=  @intJobsID

--Delete the mapErrors
DELETE
FROM	mapErrors
WHERE	mapJobsID=  @intJobsID

--Delete the mapFileCreator
DELETE
FROM	mapFileCreator
WHERE	mapJobsID=  @intJobsID

--Delete the mapJobsFileFormats
DELETE
FROM	mapJobsFileFormats
WHERE	mapJobsID=  @intJobsID

--Delete the mapJobsPrefs
DELETE
FROM	mapJobsPrefs
WHERE	mapJobsID=  @intJobsID

--Delete the mapJobs
DELETE
FROM	mapJobs
WHERE	mapJobsID=  @intJobsID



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
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
