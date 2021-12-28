CREATE PROCEDURE stage.sp_TC_834_RemoveOrphanedDependents
						(
						@intEmployersID as int,
						@intJobsID as int
						)


AS


/******************************************************************
Purpose :	Removes any Dependent records who are on a file without 
		their subscriber.  (Surviving insureds should be moved 
		to the Subscriber position by setting INS01 to 'Y'; this
		code will not affect those records.)

Inputs  :   	EmployersID, JobID
		
Returns :   	None

History:	
		Nathan Johnson		12/20/2004	Created

		Nathan Johnson		02/02/2005	Modified
		Added code to remove DEP records if Subscriber isn't in the DataOut834INS table at all.





*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*-----------------------------------------
declare @intEmployersID int,
	@intJobsID int
select	@intEmployersID = 50,
	@intJobsID = 471
-----------------------------------------*/

-- Remove DEP records where Subscriber's record is in the DataOut table, but IncludeInFile != 1.
UPDATE 	INS_Dep
SET	IncludeInFile = 86
FROM 	DataOut834INS INS_Sub
JOIN 	DataOut834INS INS_Dep
	ON 	INS_Sub.mapJobsID = INS_Dep.mapJobsID 
	AND 	INS_Sub.SubscriberMapperID = INS_Dep.SubscriberMapperID
	AND 	INS_Sub.IsSubscriber = 1
	AND 	INS_Dep.IsSubscriber = 0
WHERE 	INS_Sub.mapJobsID = @intJobsID
AND 	INS_Sub.IncludeInFile != 1
AND 	INS_Dep.IncludeInFile = 1
AND	INS_Dep.INS01_Yes_No_Cond_Resp_Code = 'N'


-- Remove DEP records where Subscriber's record is NOT in the DataOut table at all.
UPDATE 	INS_Dep
SET	IncludeInFile = 86
FROM 	DataOut834INS INS_Dep 
LEFT OUTER JOIN DataOut834INS INS_Sub
	ON 	INS_Sub.mapJobsID = INS_Dep.mapJobsID 
	AND 	INS_Sub.SubscriberMapperID = INS_Dep.SubscriberMapperID
	AND 	INS_Sub.IsSubscriber = 1
	AND 	INS_Dep.IsSubscriber = 0
WHERE 	INS_Dep.mapJobsID = @intJobsID
AND 	INS_Sub.MapperID IS NULL
AND 	INS_Dep.IncludeInFile = 1
AND	INS_Dep.INS01_Yes_No_Cond_Resp_Code = 'N'


-- Propogate Changes to all other record types.
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
					@intJobsID,
					'DataOut834INS',
					86		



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
			WHEN 1 THEN 'Error There was a Problem Removing Expired Term Records'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
