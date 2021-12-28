CREATE PROCEDURE stage.sp_br_DeleteDataOutBAFFTables 
				(
					@intEmployersID	int,
					@intJobsID	int
				)

AS


/******************************************************************
Purpose :	This Proc will delete data from the DataOutBAFF Tables

Inputs  :   EmployersID
			JobID
		
Returns :   None


History:	Nathan Johnson 		03/04/2005	Created

			Richard W Collins	10/11/2005	Modified
			Per TD #284 - Removed job concurrency logic to prevent data from being kept in the
			DataOutBAFF tables in case of a SQL Server failure.






*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

/*-------------------------------------
DECLARE @intEmployersID 	int
	@intJobsID		int
SET	@intEmployersID 	= 50
	@intJobsID		= 471
  -------------------------------------*/
-- Create a table to hold the mapJobsID that are 
-- now running (will include current job).
CREATE TABLE #ActiveJobs (mapJobsID int)

--INSERT INTO #ActiveJobs
--	select mapJobsID from mapJobsQueue
--	where status = 5


-- Delete Data from DataOutBAFF tables for all jobs 
-- (including the current one), but NOT for any other
-- running now.
DELETE 	DO 
FROM	DataOutBAFFBeneficiaryCoveragePercents DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFCOBCoverage DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFCOBCoverageAssignment DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFDependentAdditionalInfo DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFDependentCoverage DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFDependents DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFDependentTerminationCoverage DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFEmployeeAdditionalInformation DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFEmployeeCoverage DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFEmployeePendingCoverage DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFEmployees DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFEmployeeTerminationCoverage DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFHeader DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFNextYearSalaries DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFOrgField DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFSalaryIllustration DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)

DELETE 	DO 
FROM	DataOutBAFFTrailer DO
LEFT OUTER JOIN	#ActiveJobs A
	ON DO.mapJobsID = A.mapJobsID
WHERE	(A.mapJobsID IS NULL)
OR	(A.mapJobsID = @intJobsID)


-- Drop the Temp Table
DROP TABLE #ActiveJobs




RETURN

ERRORHANDLER:

	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'There was an error.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
