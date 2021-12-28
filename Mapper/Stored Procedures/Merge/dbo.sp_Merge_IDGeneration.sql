create procedure stage.sp_Merge_IDGeneration
	(
	@intEmployersID		as int, 
	@intJobsID 			as int,
	@intCount			as int,
	@intPersonsIDBegin	as int,
	@intPersonsIDEnd	as int,
	@intLogonIDBegin	as int,
	@intLogonIDEnd		as int
	)

AS


/******************************************************************
Purpose :	This Proc will set new PersonsIDs & LogonIDs

Inputs  :   EmployersID
			JobsID
		
Returns :   None

Authors	:	Bobby Viall			Created:	04/21/2009

History:				

Notes:		Created under BAEDI TD#3459

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int

SET		@intEmployersID 	=	xx
SET		@intJobsID			=	xx

EXEC 	sp_Merge_IDGeneration 	@intEmployersID, 
								@intJobsID,
								@intCount,
								@intPersonsIDBegin,
								@intPersonsIDEnd,
								@intLogonIDBegin,
								@intLogonIDEnd

*******************************************************************/

DECLARE	@bError								bit
DECLARE	@varSPName							varchar(255)
DECLARE	@varMessage							varchar(255)
DECLARE	@varErrorLogMsg						varchar(255)

/********************************************
DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intCount			int
DECLARE		@intPersonsIDBegin	int
DECLARE		@intPersonsIDEnd	int
DECLARE		@intLogonIDBegin	int
DECLARE		@intLogonIDEnd		int

SET			@intEmployersID 	=	xx
SET			@intJobsID			=	xx
SET			@intCount			=	xx
SET			@intPersonsIDBegin	=	xx
SET			@intPersonsIDEnd	=	xx
SET			@intLogonIDBegin	=	xx
SET			@intLogonIDEnd		=	xx
*********************************************/

--	Assign PersonsIDs & LogonIDs to PersonsSync
SET @varErrorLogMsg = 'Assign PersonsIDs & LogonIDs to PersonsSync'

IF (@intCount > 0)
	BEGIN
		SET @varErrorLogMsg = 'Insert Into #tmpPersonsSync.NewPersonsID & #tmpPersonsSync.NewLogonID'

		SELECT	SSN, @intPersonsIDBegin AS 'NewPersonsID', @intLogonIDBegin AS 'NewLogonID',
				IDENTITY(int, 0,1) AS 'RecordID'
		INTO	#tmpPersonsSync
		FROM	Persons50
		WHERE	mapJobsID		= @intJobsID
			AND ChangeFlag		= 'I'
	
		IF @@ERROR != 0 
			BEGIN
				SET @bError	= 1
				GOTO ERRORHANDLER
			END

		SET @varErrorLogMsg = 'Update #tmpPersonsSync.NewPersonsID & #tmpPersonsSync.NewLogonID'

		UPDATE	#tmpPersonsSync 
		SET		NewPersonsID	= NewPersonsID + RecordID,
				NewLogonID		= NewLogonID + RecordID	

		IF @@ERROR != 0 
			BEGIN
				SET @bError	= 1
				GOTO ERRORHANDLER
			END

		SET @varErrorLogMsg = 'Update Persons50.CampusPersonsID & PersonsSync.LogonID'

		UPDATE	p
		SET		p.CampusPersonsID	= tmp.NewPersonsID,
				p.LogonID			= tmp.NewLogonID
		FROM	Persons50 p
		INNER JOIN #tmpPersonsSync tmp
			ON	p.SSN				= tmp.SSN
		WHERE	p.mapJobsID			= @intJobsID
			AND p.ChangeFlag		= 'I'
	
		IF @@ERROR != 0 
			BEGIN
				SET @bError	= 1
				GOTO ERRORHANDLER
			END
	END	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END



--	Assign LogonIDs to incLogonSync
SET @varErrorLogMsg = 'Assign LogonIDs to incLogonSync'

UPDATE	l
SET		l.LogonID		= p.LogonID
FROM	incLogonSync l
INNER JOIN Persons50 p
	ON	p.mapJobsID		= l.mapJobsID
	AND	p.InitialUserName		= l.UserName --use InitialUserName because it is formatted (BSG)
WHERE	p.mapJobsID		= @intJobsID
	AND p.ChangeFlag	= 'I'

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
