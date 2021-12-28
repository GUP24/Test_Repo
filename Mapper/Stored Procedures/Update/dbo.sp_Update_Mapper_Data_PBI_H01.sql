CREATE PROCEDURE stage.sp_Update_Mapper_Data_PBI_H01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD for Pitney Bowes (PBI)

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				04/11/2007

History:	

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_PBI_H01 101, 1024
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intmapErrorCodesID		int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 101
	SET @intJobsID 				= 1024
*/

/******************************************************************
		If the 
		then do not update the AddressChangeDate field.
*******************************************************************/

UPDATE	P
SET		[LeaveOfAbsenceReturnDate] 	= 	CONVERT(varchar, DateAdd(d,-1, GETDATE()), 101)

FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND CP.[eePersonStatusID] in ('4','10')  -- LOA status
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL
AND		P.[eePersonStatusID] = '14'
AND		P.[LeaveOfAbsenceReturnDate] IS NULL


-- reset error message for LOA return date since it is no longer null
UPDATE P
SET		[LeaveOfAbsenceReturnDate] 	= 	CONVERT(varchar, DateAdd(d,-1, GETDATE()), 101),
		[ErrorFlag] 	= 	NULL
FROM	BAFFInEmployees AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[mapEmployersID]
												AND CP.[SSN]			=	P.[SSN]
												AND CP.[eePersonStatusID] in ('4','10')  -- LOA status
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[PersonStatusID] = '14'
AND		P.[ErrorFlag]	=	622 -- LeaveOfAbsenceReturnDate error code


UPDATE	P
SET		[ChangeFlag] 	= 	'S'
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND CP.[eePersonStatusID] in ('4','10')  -- LOA status
		INNER JOIN mapErrors AS ME				ON 	P.[mapJobsID] 		= 	ME.[mapJobsID]
												AND P.[PersonsID]		=	ME.[RecordID]
												AND ME.[mapErrorCodesID] = 622
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL
AND		P.[eePersonStatusID] = '14'
AND		P.[ChangeFlag]	= 'E'

DELETE
FROM mapErrors
WHERE mapErrorCodesID = 622
AND mapJobsID = @intJobsID





/*
select *
from persons50
where ssn = '606-64-4711'
and no record in mapErrors for personsid other than 622

select *
from baffinemployees
where ssn = '606-64-4711'

select *
from mapErrors
where mapErrorCodesID = 622
and mapJobsID = 1024
*/






/*
UPDATE	P
SET		[LeaveOfAbsenceReturnDate] 	= 	CONVERT(varchar, DateAdd(d,-1, GETDATE()), 101)
FROM	BAFFInEmployees AS P

		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[mapEmployersID]
												AND CP.[SSN]			=	P.[SSN]
												AND CP.[eePersonStatusID] in ('4','10')  -- LOA status
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[PersonStatusID] = '14'
AND		P.[LeaveOfAbsenceReturnDate] IS NULL
*/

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
			WHEN 1 THEN 'Error There was a Problem Updating LeaveOfAbsenceReturnDate with GETDATE'
			
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
