CREATE PROCEDURE stage.sp_Merge_Sync_Edits
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure does the final sync edits before
			the data is moved to Campus. The logic was retrieved
			from the VB6 sync object.
			

Inputs  :   @intEmployersID
			@intJobsID
		
Returns :   None

Authors	:	Gopala								04/21/2009		TD #3458

History:	
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)
DECLARE @varLogMsg				varchar(200)

Declare @DefaultUserFlag int  
Declare @UserPwdID int  

DECLARE @varStoredProc			varchar(200)
SET @varStoredProc = 'sp_Merge_Sync_Edits'

/******************************************************************
	Create UserID and Passwords
******************************************************************/

SET @varLogMsg = 'Sync merge edits'

/******************************************************************
		Address Change Date
		If Mapper Zip not equal to Campus Zip OR Rehire
		Use Mapper Address Change Date 
		Else use Campus Address Change Date
*******************************************************************/
SET @varLogMsg = 'Sync merge edits - Address Change Date'

UPDATE	P
SET		[AddressChangeDate] 	= 	CP.[AddressChangeDate]
FROM	PersonsSync AS P
		INNER JOIN PersonsCampus CP
			ON 	P.[mapJobsID]	=	CP.[mapJobsID]
			AND P.[PersonsID] 	= 	CP.[PersonsID]
			AND P.[Zip]			=	CP.[Zip]
WHERE	P.[mapJobsID] 			=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END	

UPDATE	P
SET		[AddressChangeDate] 	= 	CP.[AddressChangeDate]
FROM	PersonsSync AS P
		INNER JOIN PersonsCampus CP
			ON 	P.[mapJobsID]	=	CP.[mapJobsID]
			AND P.[PersonsID] 	= 	CP.[PersonsID]
			AND CP.[eePersonStatusID]	IN (1,3)
			AND CP.[TerminationDate] IS NOT NULL
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[eePersonStatusID]			=	14

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END	

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/******************************************************************
		Class Change Date
*******************************************************************/
SET @varLogMsg = 'Sync merge edits - Class Date Change'

UPDATE	P
SET		[ClassDate] 	= 	CP.[ClassDate]
FROM	PersonsSync AS P
		INNER JOIN PersonsCampus CP
			ON 	P.[mapJobsID]	=	CP.[mapJobsID]
			AND P.[PersonsID] 	= 	CP.[PersonsID]
			AND P.[eeClassID]	=	CP.[eeClassID]
			AND P.[eePersonStatusID] =	CP.[eePersonStatusID]
WHERE	P.[mapJobsID] 			=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END	

/******************************************************************
		Location Change Date
*******************************************************************/
SET @varLogMsg = 'Sync merge edits - Location Change Date'

UPDATE	P
SET		[LocationChangeDate] 	= 	CP.[LocationChangeDate]
FROM	PersonsSync AS P
		INNER JOIN PersonsCampus CP
			ON 	P.[mapJobsID]	=	CP.[mapJobsID]
			AND P.[PersonsID] 	= 	CP.[PersonsID]
			AND P.[EmployersLocationID]	=	CP.[EmployersLocationID]
WHERE	P.[mapJobsID] 			=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END	


/******************************************************************
		Paycycle Change Date
*******************************************************************/
SET @varLogMsg = 'Sync merge edits - Paycycle Change Date'
/*
UPDATE	P
SET		[LocationChangeDate] 	= 	CP.[LocationChangeDate]
FROM	PersonsSync AS P
		INNER JOIN PersonsCampus CP
			ON 	P.[mapJobsID]	=	CP.[mapJobsID]
			AND P.[PersonsID] 	= 	CP.[SSN]
			AND P.[LocationID]	=	CP.[LocationID]
WHERE	P.[mapJobsID] 			=	@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END	
*/

/*

Address change date

if mapperzip<>campuszip or rehire
	use mapperaddresschangedate
else 	use campusaddresschangedate


===
Classdate

if mapperclassid <> campusclassid
	use mapperclassdate
else
	if mapperpersonstatusid=14 and campuspersonsstatusid = 1 or 3
		use mapper classdate
	else	use campus classdate
===
locationchangedate

if mapper locationid<>campus locationid or rehire
	use mapperlocationchangedate
else 	use campuslocationchangedate

===
paycycleid
if mapper paycycleid <> campus paycycleid
	perform syncpaycycle

===

*/




IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate - ReHire', 1, -1, @@ERROR

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem creating userid and password'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
