create procedure stage.sp_Update_Mapper_Data_Sapient
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will perform the final updates to data prior to sync with Campus
			for the Sapient H02 Demo Load

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	Created		TD #2330 (BAEDI) AND ITG #53925

History:	
											
Sample:

exec 	sp_Update_Mapper_Data_Sapient 18, 221
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 18
	SET @intJobsID 				= 221
*/



-- Set ClassDate = HireDate where ClassDate < HireDate
UPDATE	PM
SET		[ClassDate] = [HireDate]
FROM	Persons50 AS PM
WHERE	PM.[mapJobsID] = @intJobsID
AND		[ClassDate] < [HireDate]



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating Class Date for New Hires'
			WHEN 2 THEN 'Error There was a Problem Updating Class Date for Rehires'
			WHEN 3 THEN 'Error There was a Problem Deleting Class_Change_But_Class_Date_Is_Null records'
			WHEN 4 THEN 'Error There was a Problem Updating Class Date'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
