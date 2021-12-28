CREATE PROCEDURE stage.sp_Update_Mapper_Data_Precept_Brocade
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			12/13/2005

History:	Thuy Bui			06/20/2006	TD #1435
											Precept Brocade H01 - Address Change Logic Update

			Gopala				4/12/2007	TD #2259
											Salary2Value logic (update for new hires and rehires
																and freeze for everyone else)
																
			Gopala				08/02/2007	TD #2444
											If the LocationChangeDate is not on the file and 
											there is a location change, then update the 
											LocationChangeDate field with the file load date.

			Gopala				4/03/2008	TD #2929
											Salary2Value logic (update for new hires and rehires
																and freeze for everyone else)
																Corrected.

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_Precept_Brocade 15, 223
*******************************************************************/

SET NOCOUNT ON

DECLARE @intMapErrorCodesID 		int
DECLARE	@intReturn					int
DECLARE @chrErrorTypeDefault		char(1)
DECLARE @varSelect 					varchar(8000)
DECLARE @vcMsg 						varchar(1000)
DECLARE @iErrNo 					int
DECLARE @intInternalReviewDefault	int
DECLARE @intExternalReviewDefault	int
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 15
	SET @intJobsID 				= 223
*/


/******************************************************************
		CY Ongoing:  Freeze Salary2Value for non new hires (existing)
					 and rehires.
		TD #2259
		
		TD #2929	Freeze Salary2Value for existing hires only
*******************************************************************/
UPDATE	P
SET		[Salary2Value] = Sal.[Salary2Value]
FROM	PersonSalaryValue50 AS P
		INNER JOIN PersonSalaryValueCampus 	AS Sal 	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
												AND	Sal.[EmployersID]	=	P.[EmployersID]
												AND	Sal.[PersonsID]		=	P.[CampusPersonsID]
WHERE	P.[mapJobsID] = @intJobsID
AND		(
			P.[CampusPersonsID] IS NOT NULL	
			AND ISNULL(P.[ChangeFlag], '')  <> 'R' -- Not rehire
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		CY Ongoing:  all new hires and rehires, insert salary 1 to salary 2
*******************************************************************/
/*no longer used per TD #2259
UPDATE	Sal
SET		[Salary2Value] = Sal.[Salary1Value]
FROM	Persons50 AS P
		INNER JOIN PersonSalaryValue50 	AS Sal 	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
												AND	Sal.[EmployersID]	=	P.[EmployersID]
												AND	Sal.[PersonsID]		=	P.[PersonsID]
WHERE	P.[mapJobsID] = @intJobsID
AND		(
			P.[CampusPersonsID] IS NULL	OR
			ISNULL(P.[ChangeFlag], '') = 'R'
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
*/
	
/******************************************************************
		Address Change Logic
		- If the AddressChangeDate is not on the file and there are 
		address changes, then update the AddressChangeDate field with 
		the file load date.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] = CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees 	AS ABI 	ON	ABI.[mapJobsID]		=	P.[mapJobsID]
													AND	ABI.[SSN]			=	P.[SSN]
													AND	ABI.[AddressChangeDate]	IS NULL
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Location Date Change Logic (TD #2444)
		- If the LocationChangeDate is not on the file and there are 
		Location changes, then update the LocationChangeDate field with 
		the file load date.
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate] = CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees 	AS ABI 	ON	ABI.[mapJobsID]		=	P.[mapJobsID]
													AND	ABI.[SSN]			=	P.[SSN]
													AND	ABI.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating Salary2Value!'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate!'
			ELSE 'Encountered an unknown problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
