CREATE PROCEDURE stage.sp_Update_Mapper_Data_Macromedia
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		09/30/2004

History:	Thuy Bui		09/30/2004		Created

			Thuy Bui		04/29/2005		The symbol tilde (~) shall be removed prior to loading the file.
											This is in Address2 field.

			Thuy Bui		07/25/2005		Document Revision # 2005.04
											Created By: Nuchada Prypiroonrojn
											On: 07/18/2005
											Details: Update inclusion exclusion criteria:
											o	If Class ID in the file = 1 and Class Id in Campus = 2, then do not update 
												Class Id and Class Date. Update other fields that are not Class id and 
												Class Date. 
											o	If State id = FC or Zip code = 99999, then do not update address fields in 
												Campus.

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Macromedia 62, 540
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 	62
	SET @intJobsID 				= 	540
*/


-- Status is LeaveOfAbsence == 4
-- Update Mapper Persons50 table with data from Campus
UPDATE	P
SET		[eePersonStatusID]			= 	CP.[eePersonStatusID],
		[LeaveofAbsenceDate]		=	CP.[LeaveofAbsenceDate],
		[LeaveofAbsenceReturnDate]	=	CP.[LeaveofAbsenceReturnDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID]			=	P.[mapJobsID]
										AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
										AND	(
												CP.[eePersonStatusID]	=	4	OR							-- LeaveOfAbsence
												P.[eePersonStatusID]	=	4								-- LeaveOfAbsence
											)
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


UPDATE	P
SET		[Address2]	= 	REPLACE ([Address2], '~' , '')
FROM	Persons50 AS P
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Document Revision # 2005.04
		Created By: Nuchada Prypiroonrojn
		On: 07/18/2005
		Details: Update inclusion exclusion criteria:
		o	If Class ID in the file = 1 and Class Id in Campus = 2, then do not update 
			Class Id and Class Date. Update other fields that are not Class id and 
			Class Date. 
		o	If State id = FC or Zip code = 99999, then do not update address fields in 
			Campus.
*******************************************************************/
UPDATE	P
SET		[eeClassID]		= 	CP.[eeClassID],
		[ClassDate]		=	CP.[ClassDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID]	=	P.[mapJobsID]
										AND	CP.[PersonsID] 	= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[eeClassID]	=	9
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[eeClassID]	=	1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


UPDATE	P
SET		[Address]	= 	CP.[Address],
		[Address2]	=	CP.[Address2],
		[City]		=	CP.[City],
		[State]		=	CP.[State],
		[Zip]		=	CP.[Zip]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID]	=	P.[mapJobsID]
										AND	CP.[PersonsID] 	= 	ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] = @intJobsID
AND		(
			CP.[State]	=	'FC'	OR
			CP.[Zip]	=	'99999'
		)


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
			WHEN 1 THEN 'Error There was a Problem Update Mapper Persons50 table with data from Campus.'
			WHEN 2 THEN 'Error There was a Problem Update LeaveOfAbsence information.'
			WHEN 3 THEN 'Error There was a Problem Update eeClassID information.'
			WHEN 4 THEN 'Error There was a Problem Update Address information.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
