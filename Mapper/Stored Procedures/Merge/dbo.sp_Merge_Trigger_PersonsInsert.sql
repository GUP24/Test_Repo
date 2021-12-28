CREATE PROCEDURE stage.sp_Merge_Trigger_PersonsInsert
	(
	@intEmployersID			as int, 
	@intJobsID 				as int,
	@intLoadLogID			as int,
	@intCampusEmployersID	as int,
	@intEmailRequestID		as int
	)

AS


/******************************************************************
Purpose :	This proc will mimic the Trg_Persons_Insert and stp_email_insert_request logic

Inputs  :   mapEmployersID
			mapJobsID
			mapFileLoadLogID
			CampusEmployersID
			max(EmailRequestID)
		
Returns :   None

Authors	:	Bobby Viall			Created:	04/22/2009

History:	Richard W Collins	Modified	06/09/2009
			Added DISTINCT clause to select queries
			
			Jeremy Gannaway		Modified	02/28/2011	QC#117750
			Added to where clauses to only include new employees
			(changeflag = 'I')

Notes:		Created under BAEDI TD#3459

Sample:

DECLARE	@intEmployersID			int
DECLARE	@intJobsID				int
DECLARE	@intLoadLogID			int
DECLARE	@intCampusEmployersID	int
DECLARE	@intEmailRequestID		int

SET		@intEmployersID 		=	xx
SET		@intJobsID				=	xx
SET		@intLoadLogID 			=	xx
SET		@intCampusEmployersID	=	xx
SET		@intEmailRequestID		=	xx

EXEC 	sp_Merge_Trigger_PersonsInsert 	@intEmployersID, 
										@intJobsID,
										@intLoadLogID,
										@intCampusEmployersID,
										@intEmailRequestID

*******************************************************************/

DECLARE	@bError				bit
DECLARE	@varSPName			varchar(255)
DECLARE	@varMessage			varchar(255)
DECLARE	@varErrorLogMsg		varchar(255)

/********************************************
DECLARE	@intEmployersID			int
DECLARE	@intJobsID				int
DECLARE	@intLoadLogID			int
DECLARE	@intCampusEmployersID	int
DECLARE	@intEmailRequestID		int

SET		@intEmployersID 		=	xx
SET		@intJobsID				=	xx
SET		@intLoadLogID 			=	xx
SET		@intCampusEmployersID	=	xx
SET		@intEmailRequestID		=	xx
*********************************************/

--	Persons Insert Logic
SET @varErrorLogMsg = 'Persons Insert Logic'


-- Create UserName & Password
-- This is taken care of during data preparation


--	Send E-mail

--	Create tmpEmailRequests
SET @varErrorLogMsg = 'Create tmpEmailRequests'

CREATE TABLE #tmpEmailRequests(RecordPosition int identity(1,1), 
		EmailRequestID int, eeEmailTypeID int, PersonsID int, EnteredTime smalldatetime, SentFlag tinyint, AuditLogonID int)

SET	@intEmailRequestID = @intEmailRequestID + 100

--	Insert Into tmpEmailRequests for New Hires
SET @varErrorLogMsg = 'Insert Into tmpEmailRequests for New Hires'

INSERT INTO #tmpEmailRequests 
		(EmailRequestID, eeEmailTypeID, PersonsID, EnteredTime, SentFlag, AuditLogonID)
SELECT 	DISTINCT @intEmailRequestID, 10, p.PersonsID, GetDate(), 0, -99
FROM	PersonsSync p
INNER JOIN camEmployerPersonStatus eps
	ON	p.EmployersID			= eps.EmployersID
	AND	p.eePersonStatusID		= eps.eePersonStatusID
	AND	eps.ReceiveEmailFlag	= 1
INNER JOIN cameeEmailTypes eet
	ON	eet.eeEmailtypesID		= 10
INNER JOIN EmailTemplatesCampus et
	ON	p.EmployersID			= et.EmployersID
WHERE	p.mapJobsID				= @intJobsID
	AND	p.TerminationDate 		IS NULL
	AND	p.DeathDate 			IS NULL
	AND	p.eeClassID 			> 0
	AND	DateDiff(day, GetDate(), DateAdd(day, 30, p.HireDate) ) < 0	-- after new hire grace period has expired
	AND	(eet.EmailTypeFlag		= 1
		OR (eet.EmailTypeFlag	= 0
			AND et.eeEmailtypesID	= 10))
	AND p.ChangeFlag			IN ('I')
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Insert Into tmpEmailRequests for New Hires with grace periodexception
SET @varErrorLogMsg = 'Insert Into tmpEmailRequests for New Hires with grace periodexception'

INSERT INTO #tmpEmailRequests 
		(EmailRequestID, eeEmailTypeID, PersonsID, EnteredTime, SentFlag, AuditLogonID)
SELECT 	DISTINCT @intEmailRequestID, 1, p.PersonsID, GetDate(), 0, -99
FROM	PersonsSync p
INNER JOIN camEmployerPersonStatus eps
	ON	p.EmployersID			= eps.EmployersID
	AND	p.eePersonStatusID		= eps.eePersonStatusID
	AND	eps.ReceiveEmailFlag	= 1
LEFT JOIN camClassesOptions co
	ON	p.EmployersID			= co.EmployersID
	AND	p.eeClassID				= co.eeClassID
WHERE	p.mapJobsID				= @intJobsID
	AND	p.TerminationDate 		IS NULL
	AND	p.DeathDate 			IS NULL
	AND	(p.eeClassID 			<= 0
		OR	DateDiff(day, GetDate(), DateAdd(day, 30, p.HireDate) ) >= 0)
	AND	co.eeClassID			IS NOT NULL	
	AND p.ChangeFlag			IN ('I')
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Insert Into tmpEmailRequests for New Hires not Eligible for Benefits
SET @varErrorLogMsg = 'Insert Into tmpEmailRequests for New Hires not Eligible for Benefits'

INSERT INTO #tmpEmailRequests 
		(EmailRequestID, eeEmailTypeID, PersonsID, EnteredTime, SentFlag, AuditLogonID)
SELECT 	DISTINCT @intEmailRequestID, 17, p.PersonsID, GetDate(), 0, -99
FROM	PersonsSync p
INNER JOIN camEmployerPersonStatus eps
	ON	p.EmployersID			= eps.EmployersID
	AND	p.eePersonStatusID		= eps.eePersonStatusID
	AND	eps.ReceiveEmailFlag	= 1
LEFT JOIN camClassesOptions co
	ON	p.EmployersID			= co.EmployersID
	AND	p.eeClassID				= co.eeClassID
WHERE	p.mapJobsID				= @intJobsID
	AND	p.TerminationDate 		IS NULL
	AND	p.DeathDate 			IS NULL
	AND	(p.eeClassID 			<= 0
		OR	DateDiff(day, GetDate(), DateAdd(day, 30, p.HireDate) ) >= 0)
	AND	co.eeClassID			IS NULL	
	AND p.ChangeFlag			IN ('I')
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Update tmpEmailRequests with new IDs
SET @varErrorLogMsg = 'Update tmpEmailRequests with new IDs'

UPDATE	#tmpEmailRequests SET EmailRequestID = EmailRequestID + RecordPosition	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Insert Into EmailRequestsSync
SET @varErrorLogMsg = 'Insert Into EmailRequestsSync'

INSERT INTO EmailRequestsSync 
		(EmailRequestID, eeEmailTypeID, PersonsID, PersonsCoverageID, AppPersonRecordID,
		DependentsID, ToRecipient, ccRecipient, bccRecipient, EnteredTime, SentFlag, 
		AuditLogonID, ProductsID, OptionsID, NYFlag)
SELECT 	EmailRequestID, eeEmailTypeID, PersonsID, NULL, NULL,
		NULL, NULL, NULL, NULL, GetDate(), 0, 
		-99, NULL, NULL, NULL
FROM	#tmpEmailRequests	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Drop table tmpEmailRequests
SET @varErrorLogMsg = 'Drop table tmpEmailRequests'

DROP TABLE #tmpEmailRequests	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

	

RETURN


ERRORHANDLER:
	-- Get the SP name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the error message in the var
	SELECT @varMessage = @varErrorLogMsg
	
	-- This will raise the error with the SP Name :: error message set above
	SET	@varMessage = @varSPName + ' :: Error at ' + ISNULL(@varMessage,'')
	PRINT (@varMessage)

	RETURN (@bError)


go
dba.stagetodbo
go
