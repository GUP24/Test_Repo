CREATE PROCEDURE stage.sp_Update_Mapper_Data_Precept_Netratings
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		03/16/2006	Created

History:	Thuy Bui		08/16/2006	If there are address changes and person is termed, then set AddressChangeDate to Campus TermDate.
										

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Precept_Netratings 89, 892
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
	
	SET @intEmployersID 		= 88
	SET @intJobsID 				= 869
*/

/******************************************************************
		If the AddressChangeDate is not on the file and there are address changes
		then update the AddressChangeDate field to the FileLoadDate.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[Zip]			!=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]		=	P.[mapJobsID]
												AND	AE.[SSN]			=	P.[SSN]
												AND	AE.[AddressChangeDate] IS NULL
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END
	

/******************************************************************
		If the LocationChangeDate is not on the file and there is a location change, 
		then update with the file load date.
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate] = CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 				= 	P.[mapJobsID]
												AND	CP.[EmployersID] 			= 	P.[EmployersID]
												AND	CP.[PersonsID] 				= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID] 	!=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]				=	P.[mapJobsID]
												AND	AE.[SSN]					=	P.[SSN]
												AND	AE.[LocationChangeDate]		IS 	NULL
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL


/******************************************************************
		If the AddressChangeDate and LocationChangeDate are not on the file and 
		this is a new hire then set both to HireDate
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate] 	= 	P.[HireDate],
		[AddressChangeDate]		=	P.[HireDate]
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]				=	P.[mapJobsID]
												AND	AE.[SSN]					=	P.[SSN]
												AND	(
														AE.[AddressChangeDate] 	IS NULL AND
														AE.[LocationChangeDate] IS NULL
													)
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END		

	
/******************************************************************
		If there are address changes and person is termed, then set AddressChangeDate to TermDate.

eePersonStatusID Description                              PersonStatusTypeFlag DataChangeDate                                         AuditLogonID 
---------------- ---------------------------------------- -------------------- ------------------------------------------------------ ------------ 
1                Termination                              0                    2002-03-31 16:14:00                                    -1000
6                Terminated-COBRA                         1                    2002-03-31 16:14:00                                    -1000
13               Terminated with Severance                1                    2002-03-31 16:14:00                                    -1000
15               Terminated with Pay                      1                    2002-03-31 16:14:00                                    -1000
16               Termination due To Misconduct            1                    2003-02-25 12:01:00                                    -1000
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CP.[TerminationDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[Zip]			!=	P.[Zip]
												AND	CP.[eePersonStatusID] IN (1, 6, 13, 15, 16)
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'
			WHEN 4 THEN 'Error There was a Problem Updating LocationChangeDate with FileLoadDate'
			WHEN 5 THEN 'Error There was a Problem Updating LocationChangeDate And AddressChangeDate with HireDate'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
