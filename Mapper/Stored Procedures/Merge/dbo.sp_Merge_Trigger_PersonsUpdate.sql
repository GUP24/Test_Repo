create procedure stage.sp_Merge_Trigger_PersonsUpdate
	(
	@intEmployersID			as int, 
	@intJobsID 				as int,
	@intLoadLogID			as int,
	@intCampusEmployersID	as int,
	@intCostProcID			as int
	)

AS


/******************************************************************
Purpose :	This proc will mimic the Trg_Persons_Update, Stp_P_PersonProfileInsert, & Stp_Change logic

Inputs  :   mapEmployersID
			mapJobsID
			mapFileLoadLogID
			CampusEmployersID
			max(CostProcessingRecordID)
		
Returns :   None

Authors	:	Bobby Viall			Created:	04/22/2009

History:	Richard W Collins	Modified:	06/10/2009
			Added join to cameeEventsCampus to fix issue with using
			cameeEvents (Mapper table differing from Campus, using a combination of fields
			between eeEvents and EmployersEvents)

Notes:		Created under BAEDI TD#3459

Sample:

DECLARE	@intEmployersID			int
DECLARE	@intJobsID				int
DECLARE	@intLoadLogID			int
DECLARE	@intCampusEmployersID	int
DECLARE	@intCostProcID			int

SET		@intEmployersID 		=	xx
SET		@intJobsID				=	xx
SET		@intLoadLogID 			=	xx
SET		@intCampusEmployersID	=	xx
SET		@intCostProcID			=	xx

EXEC 	sp_Merge_Trigger_PersonsUpdate 	@intEmployersID, 
										@intJobsID,
										@intLoadLogID,
										@intCampusEmployersID,
										@intCostProcID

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
DECLARE	@intCostProcID			int

SET		@intEmployersID 		=	xx
SET		@intJobsID				=	xx
SET		@intLoadLogID 			=	xx
SET		@intCampusEmployersID	=	xx
SET		@intCostProcID			=	xx
*********************************************/

--	Persons Update Logic
SET @varErrorLogMsg = 'Persons Update Logic'


-- If there is no change in person status

-- Long Term Disability
SET @varErrorLogMsg = 'Insert Into PPP, same status, LTD'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LTDDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	= pc.eePersonStatusID
	AND	ps.LTDDate			IS NOT NULL
	AND	ps.eePersonStatusID	IN (17)
	AND	Datediff(day, pc.LTDDate, ps.LTDDate) <> 0
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	

-- Leave of Absence
SET @varErrorLogMsg = 'Insert Into PPP, same status, LOA'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LeaveofAbsenceDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID		= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName			= 'Status to ' + eps.Description
WHERE	ps.mapJobsID			= @intJobsID
	AND	ps.eePersonStatusID		= pc.eePersonStatusID
	AND	ps.LeaveofAbsenceDate	IS NOT NULL
	AND	ps.eePersonStatusID 	IN (4,10,18,19,20)
	AND	Datediff(day, pc.LeaveofAbsenceDate, ps.LeaveofAbsenceDate) <> 0
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- Retirement
SET @varErrorLogMsg = 'Insert Into PPP, same status, Retirement'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.RetirementDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	= pc.eePersonStatusID
	AND	ps.RetirementDate	IS NOT NULL
	AND	ps.eePersonStatusID IN (3,9)
	AND	Datediff(day, pc.RetirementDate, ps.RetirementDate) <> 0
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- Death
SET @varErrorLogMsg = 'Insert Into PPP, same status, Death'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.DeathDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	= pc.eePersonStatusID
	AND	ps.DeathDate		IS NOT NULL
	AND	ps.eePersonStatusID IN (2)
	AND	Datediff(day, pc.DeathDate, ps.DeathDate) <> 0	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END		

-- Termination
SET @varErrorLogMsg = 'Insert Into PPP, same status, Termination'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.TerminationDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	= pc.eePersonStatusID
	AND	ps.TerminationDate	IS NOT NULL
	AND	ps.eePersonStatusID IN (1,5,13,15,16)
	AND	Datediff(day, pc.TerminationDate, ps.TerminationDate) <> 0
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


-- If there is a change in person status...

-- Old Status is ACTIVE

-- New Status is LONG TERM DISABILITY
SET @varErrorLogMsg = 'Insert Into PPP, status change, ACTIVE to LTD'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LTDDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.LTDDate			IS NOT NULL
	AND	pc.eePersonStatusID	IN (14)
	AND	ps.eePersonStatusID	IN (17)	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

-- New Status is LEAVE OF ABSENCE
SET @varErrorLogMsg = 'Insert Into PPP, status change, ACTIVE to LOA'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LeaveofAbsenceDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID		= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName			= 'Status to ' + eps.Description
WHERE	ps.mapJobsID			= @intJobsID
	AND	ps.eePersonStatusID		!= pc.eePersonStatusID
	AND	ps.LeaveofAbsenceDate	IS NOT NULL
	AND	pc.eePersonStatusID		IN (14)
	AND	ps.eePersonStatusID 	IN (4,10,18,19,20)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- New Status is RETIREMENT
SET @varErrorLogMsg = 'Insert Into PPP, status change, ACTIVE to RETIREMENT'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.RetirementDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.RetirementDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (14)
	AND	ps.eePersonStatusID IN (3,9)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- New Status is DEATH
SET @varErrorLogMsg = 'Insert Into PPP, status change, ACTIVE to DEATH'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.DeathDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.DeathDate		IS NOT NULL
	AND	pc.eePersonStatusID	IN (14)
	AND	ps.eePersonStatusID IN (2)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END		

-- New  Status is TERMINATION
SET @varErrorLogMsg = 'Insert Into PPP, status change, ACTIVE to TERM'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.TerminationDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.TerminationDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (14)
	AND	ps.eePersonStatusID IN (1,5,13,15,16)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
	
-- Old Status is TERMINATION

-- New Status is ACTIVE
SET @varErrorLogMsg = 'Insert Into PPP, status change, TERM to ACTIVE'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.HireDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.HireDate			IS NOT NULL
	AND	pc.eePersonStatusID	IN (1,5,13,15,16)
	AND	ps.eePersonStatusID IN (14)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Update PersonsSync, status change, set LastTerminationDate = old TerminationDate'	
UPDATE	ps
SET		ps.LastTerminationDate	= pc.TerminationDate
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
WHERE	ps.mapJobsID			= @intJobsID
	AND	ps.eePersonStatusID		!= pc.eePersonStatusID
	AND	ps.HireDate				IS NOT NULL
	AND	pc.eePersonStatusID		IN (1,5,13,15,16)
	AND	ps.eePersonStatusID		IN (14)
	AND	DateDiff(day, pc.HireDate, ps.HireDate) != 0
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


-- New Status is RETIREMENT
SET @varErrorLogMsg = 'Insert Into PPP, status change, TERM to RETIREMENT'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.RetirementDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.RetirementDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (1,5,13,15,16)
	AND	ps.eePersonStatusID IN (3,9)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- New Status is DEATH
SET @varErrorLogMsg = 'Insert Into PPP, status change, TERM to DEATH'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.DeathDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.DeathDate		IS NOT NULL
	AND	pc.eePersonStatusID	IN (1,5,13,15,16)
	AND	ps.eePersonStatusID IN (2)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	

-- New  Status is TERMINATION
SET @varErrorLogMsg = 'Insert Into PPP, status change, TERM to TERM'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.TerminationDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.TerminationDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (1,5,13,15,16)
	AND	ps.eePersonStatusID IN (1,5,13,15,16)
	AND	(Datediff(day, pc.TerminationDate, ps.TerminationDate) <> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
	
-- Old Status is DEATH

-- New Status is ACTIVE
SET @varErrorLogMsg = 'Insert Into PPP, status change, DEATH to ACTIVE'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.HireDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.HireDate			IS NOT NULL
	AND	pc.eePersonStatusID	IN (2)
	AND	ps.eePersonStatusID IN (14)
	AND	(DateDiff(day, pc.HireDate, ps.HireDate) = 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
	
-- Old Status is RETIREMENT

-- New Status is ACTIVE
SET @varErrorLogMsg = 'Insert Into PPP, status change, RETIREMENT to ACTIVE'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.HireDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.HireDate			IS NOT NULL
	AND	pc.eePersonStatusID	IN (3,9)
	AND	ps.eePersonStatusID IN (14)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

-- New Status is RETIREMENT
SET @varErrorLogMsg = 'Insert Into PPP, status change, RETIREMENT to RETIREMENT'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.RetirementDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.RetirementDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (3,9)
	AND	ps.eePersonStatusID IN (3,9)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- New Status is DEATH
SET @varErrorLogMsg = 'Insert Into PPP, status change, RETIREMENT to DEATH'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.DeathDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.DeathDate		IS NOT NULL
	AND	pc.eePersonStatusID	IN (3,9)
	AND	ps.eePersonStatusID IN (2)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
	
-- Old Status is LEAVE OF ABSENCE

-- New Status is ACTIVE
SET @varErrorLogMsg = 'Insert Into PPP, status change, LOA to ACTIVE'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LeaveofAbsenceReturnDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID			= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName				= 'Status to ' + eps.Description
WHERE	ps.mapJobsID				= @intJobsID
	AND	ps.eePersonStatusID			!= pc.eePersonStatusID
	AND	ps.LeaveofAbsenceReturnDate	IS NOT NULL
	AND	pc.eePersonStatusID			IN (4,10,18,19,20)
	AND	ps.eePersonStatusID 		IN (14)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

-- New Status is LONG TERM DISABILITY	
SET @varErrorLogMsg = 'Insert Into PPP, status change, LOA to LTD'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LTDDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.LTDDate			IS NOT NULL
	AND	pc.eePersonStatusID	IN (4,10,18,19,20)
	AND	ps.eePersonStatusID	IN (17)	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	

-- New Status is LEAVE OF ABSENCE
SET @varErrorLogMsg = 'Insert Into PPP, status change, LOA to LOA'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LeaveofAbsenceDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID		= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName			= 'Status to ' + eps.Description
WHERE	ps.mapJobsID			= @intJobsID
	AND	ps.eePersonStatusID		!= pc.eePersonStatusID
	AND	ps.LeaveofAbsenceDate	IS NOT NULL
	AND	pc.eePersonStatusID		IN (4,10,18,19,20)
	AND	ps.eePersonStatusID 	IN (4,10,18,19,20)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

-- New Status is RETIREMENT
SET @varErrorLogMsg = 'Insert Into PPP, status change, LOA to RETIREMENT'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.RetirementDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.RetirementDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (4,10,18,19,20)
	AND	ps.eePersonStatusID IN (3,9)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- New Status is DEATH
SET @varErrorLogMsg = 'Insert Into PPP, status change, LOA to DEATH'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.DeathDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.DeathDate		IS NOT NULL
	AND	pc.eePersonStatusID	IN (4,10,18,19,20)
	AND	ps.eePersonStatusID IN (2)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END		

-- New  Status is TERMINATION
SET @varErrorLogMsg = 'Insert Into PPP, status change, LOA to TERM'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.TerminationDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.TerminationDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (4,10,18,19,20)
	AND	ps.eePersonStatusID IN (1,5,13,15,16)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
	
-- Old Status is LONG TERM DISABILITY

-- New Status is ACTIVE
SET @varErrorLogMsg = 'Insert Into PPP, status change, LTD to ACTIVE'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LTDReturnDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.LTDReturnDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (17)
	AND	ps.eePersonStatusID IN (14)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

-- New Status is LONG TERM DISABILITY
SET @varErrorLogMsg = 'Insert Into PPP, status change, LTD to LTD'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LTDDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.LTDDate			IS NOT NULL
	AND	pc.eePersonStatusID	IN (17)
	AND	ps.eePersonStatusID	IN (17)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END		

-- New Status is LEAVE OF ABSENCE
SET @varErrorLogMsg = 'Insert Into PPP, status change, LTD to LOA'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.LeaveofAbsenceDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID		!= pc.eePersonStatusID
	AND	ps.LeaveofAbsenceDate	IS NOT NULL
	AND	pc.eePersonStatusID		IN (17)
	AND	ps.eePersonStatusID 	IN (4,10,18,19,20)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

-- New Status is RETIREMENT
SET @varErrorLogMsg = 'Insert Into PPP, status change, LTD to RETIREMENT'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.RetirementDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.RetirementDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (17)
	AND	ps.eePersonStatusID IN (3,9)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			

-- New Status is DEATH
SET @varErrorLogMsg = 'Insert Into PPP, status change, LTD to DEATH'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.DeathDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.DeathDate		IS NOT NULL
	AND	pc.eePersonStatusID	IN (17)
	AND	ps.eePersonStatusID IN (2)	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	

-- New  Status is TERMINATION
SET @varErrorLogMsg = 'Insert Into PPP, status change, LTD to TERM'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.TerminationDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.TerminationDate	IS NOT NULL
	AND	pc.eePersonStatusID	IN (17)
	AND	ps.eePersonStatusID IN (1,5,13,15,16)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
	
-- Old Status is TERMINATED-COBRA

-- New Status is ACTIVE
SET @varErrorLogMsg = 'Insert Into PPP, status change, TERM-COBRA to ACTIVE'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.HireDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.HireDate			IS NOT NULL
	AND	pc.eePersonStatusID	IN (17)
	AND	ps.eePersonStatusID IN (14)	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END		

-- New Status is DEATH
SET @varErrorLogMsg = 'Insert Into PPP, status change, TERM-COBRA to DEATH'	
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, ee.eeEventsID, pc.eePersonStatusID, ps.eePersonStatusID, ps.DeathDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
INNER JOIN	cameePersonStatus eps
	ON	ps.eePersonStatusID	= eps.eePersonStatusID
INNER JOIN	cameeEventsCampus ee
	ON	ee.EventName		= 'Status to ' + eps.Description
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eePersonStatusID	!= pc.eePersonStatusID
	AND	ps.DeathDate		IS NOT NULL
	AND	pc.eePersonStatusID	IN (17)
	AND	ps.eePersonStatusID IN (2)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


	
-- Class change	
SET @varErrorLogMsg = 'Update PPP, Class change'	
UPDATE 	ppp
SET 	NewValue	 		= ps.eeClassID,
		EventDate			= ps.ClassDate,
		ProcessFlag 		= 0
FROM	PersonProfileProcessingSync ppp
INNER JOIN PersonsSync ps
	ON	ps.mapJobsID		= ppp.mapJobsID
	AND	ps.PersonsID		= ppp.PersonsID
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
WHERE 	ps.mapJobsID		= @intJobsID
	AND	ps.eeClassID 		!= pc.eeClassID
	AND ppp.eeEventsID 		= 22
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Insert Into PPP, Class change'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, 22, pc.eeClassID, ps.eeClassID, ps.ClassDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
LEFT JOIN PersonProfileProcessingSync ppp	
	ON	ps.mapJobsID		= ppp.mapJobsID
	AND	ps.PersonsID		= ppp.PersonsID
	AND ppp.eeEventsID 		= 22
WHERE	ps.mapJobsID		= @intJobsID
	AND	ps.eeClassID 		!= pc.eeClassID
	AND	ppp.PersonsID		IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Update PersonsSync, Class NO change, set PreviouseeClassID = OLD PreviouseeClassID'
UPDATE	ps
SET		PreviouseeClassID 	= pc.PreviouseeClassID
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
WHERE 	ps.mapJobsID		= @intJobsID
	AND	ps.eeClassID 		= pc.eeClassID
	AND	ps.PreviouseeClassID 		!= pc.PreviouseeClassID
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Update PersonsSync, Class change, set PreviouseeClassID = old eeClassID'
UPDATE	ps
SET		PreviouseeClassID 	= pc.eeClassID
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
WHERE 	ps.mapJobsID		= @intJobsID
	AND	ps.eeClassID 		!= pc.eeClassID
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

	
-- Address change
SET @varErrorLogMsg = 'Update PPP, Address change'	
UPDATE 	ppp
SET 	NewValue	 			= ps.State + '_' + ps.Zip + '_' + IsNull(ps.OverrideState,0) + '_' + IsNull(ps.OverrideZip,0) + '_' + Cast(ps.EmployersLocationID as varchar),
		EventDate				= ps.AddressChangeDate,
		ProcessFlag 			= 0
FROM	PersonProfileProcessingSync ppp
INNER JOIN PersonsSync ps
	ON	ps.mapJobsID			= ppp.mapJobsID
	AND	ps.PersonsID			= ppp.PersonsID
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
WHERE 	ps.mapJobsID			= @intJobsID
	AND	(	ps.State				!= pc.State
		OR	ps.Zip 					!= pc.Zip
		OR	ps.OverrideState 		!= pc.OverrideState
		OR	Left(ps.OverrideZip,5)	!= Left(pc.OverrideZip,5))
	AND ppp.eeEventsID 			= 24
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Insert Into PPP, Address change'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, 24, 
		pc.State + '_' + pc.Zip + '_' + IsNull(pc.OverrideState,0) + '_' + IsNull(pc.OverrideZip,0) + '_' + Cast(pc.EmployersLocationID as varchar), 
		ps.State + '_' + ps.Zip + '_' + IsNull(ps.OverrideState,0) + '_' + IsNull(ps.OverrideZip,0) + '_' + Cast(ps.EmployersLocationID as varchar),
		ps.AddressChangeDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
LEFT JOIN PersonProfileProcessingSync ppp	
	ON	ps.mapJobsID			= ppp.mapJobsID
	AND	ps.PersonsID			= ppp.PersonsID
	AND ppp.eeEventsID 			= 24
WHERE	ps.mapJobsID			= @intJobsID
	AND	(	ps.State 				!= pc.State
		OR	ps.Zip 					!= pc.Zip
		OR	ps.OverrideState 		!= pc.OverrideState
		OR	Left(ps.OverrideZip,5)	!= Left(pc.OverrideZip,5))
	AND	ppp.PersonsID			IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

-- Location change
SET @varErrorLogMsg = 'Update PPP, Location change'	
UPDATE 	ppp
SET 	NewValue	 			= ps.EmployersLocationID,
		EventDate				= ps.LocationChangeDate,
		ProcessFlag 			= 0
FROM	PersonProfileProcessingSync ppp
INNER JOIN PersonsSync ps
	ON	ps.mapJobsID			= ppp.mapJobsID
	AND	ps.PersonsID			= ppp.PersonsID
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
WHERE 	ps.mapJobsID			= @intJobsID
	AND	ps.EmployersLocationID != pc.EmployersLocationID
	AND ppp.eeEventsID 			= 60
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Insert Into PPP, Location change'
INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID)
SELECT	ps.mapEmployersID, ps.mapJobsID, ps.mapFileLoadLogID, ps.PersonsID, ps.EmployersID, 60, pc.EmployersLocationID, ps.EmployersLocationID, ps.LocationChangeDate, 0, -99
FROM	PersonsSync ps
INNER JOIN	PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
LEFT JOIN PersonProfileProcessingSync ppp	
	ON	ps.mapJobsID			= ppp.mapJobsID
	AND	ps.PersonsID			= ppp.PersonsID
	AND ppp.eeEventsID 			= 60
WHERE	ps.mapJobsID			= @intJobsID
	AND	ps.EmployersLocationID != pc.EmployersLocationID
	AND	ppp.PersonsID			IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


-- Update of LTD Return Date and LOA Return Date

SET @varErrorLogMsg = 'Update PersonsSync, LTDReturnDate to TerminationDate'
UPDATE	PersonsSync
SET		LTDReturnDate 				= TerminationDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (1,5,13,15,16)
	AND	LTDDate 					IS NOT NULL
	AND LTDReturnDate 				IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Update PersonsSync, LOAReturnDate to TerminationDate'
UPDATE	PersonsSync
SET		LeaveofAbsenceReturnDate	= TerminationDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (1,5,13,15,16)
	AND	LeaveofAbsenceDate			IS NOT NULL
	AND LeaveofAbsenceReturnDate	IS NULL	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Update PersonsSync, LTDReturnDate to RetirementDate'
UPDATE	PersonsSync
SET		LTDReturnDate 				= RetirementDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (3,9)
	AND	LTDDate 					IS NOT NULL
	AND LTDReturnDate 				IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Update PersonsSync, LOAReturnDate to RetirementDate'
UPDATE	PersonsSync
SET		LeaveofAbsenceReturnDate	= RetirementDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (3,9)
	AND	LeaveofAbsenceDate			IS NOT NULL
	AND LeaveofAbsenceReturnDate	IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	
	
SET @varErrorLogMsg = 'Update PersonsSync, LTDReturnDate to DeathDate'
UPDATE	PersonsSync
SET		LTDReturnDate 				= DeathDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (2)
	AND	LTDDate 					IS NOT NULL
	AND LTDReturnDate 				IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Update PersonsSync, LOAReturnDate to DeathDate'
UPDATE	PersonsSync
SET		LeaveofAbsenceReturnDate	= DeathDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (2)
	AND	LeaveofAbsenceDate			IS NOT NULL
	AND LeaveofAbsenceReturnDate	IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	
	
SET @varErrorLogMsg = 'Update PersonsSync, LTDReturnDate to LOADate'
UPDATE	PersonsSync
SET		LTDReturnDate 				= LeaveofAbsenceDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (4,10,18,19,20)
	AND	LTDDate 					IS NOT NULL
	AND LTDReturnDate 				IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Update PersonsSync, LOAReturnDate to LTDDate'
UPDATE	PersonsSync
SET		LeaveofAbsenceReturnDate	= LTDDate
WHERE	mapJobsID					= @intJobsID
	AND	eePersonStatusID 			IN (17)
	AND	LeaveofAbsenceDate			IS NOT NULL
	AND LeaveofAbsenceReturnDate	IS NULL
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END




-- Update incLogonSync
SET @varErrorLogMsg = 'Update incLogonSync, Disable Logon'
UPDATE	il
SET		FirstLogon 				= 2,
		ChangeFlag				= CASE il.ChangeFlag
									WHEN	'I'	THEN	'I'
									ELSE	'U'
								  END, 
		AuditLogonID 			= -99
FROM	incLogonSync il
INNER JOIN PersonsSync ps
	ON	il.LogonID				= ps.LogonID
INNER JOIN camEmployerPersonStatus eps
	ON	eps.EmployersID			= ps.EmployersID
	AND	eps.eePersonStatusID	= ps.eePersonStatusID	
WHERE	il.mapJobsID			= @intJobsID
	AND	il.FirstLogon			IN (0,1)
	AND	eps.DisableLogonFlag	= 0			-- Disable Logon
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

SET @varErrorLogMsg = 'Update incLogonSync, Enable Logon'
UPDATE	il
SET		FirstLogon 				= 0,
		ChangeFlag				= CASE il.ChangeFlag
									WHEN	'I'	THEN	'I'
									ELSE	'U'
								  END,
		AuditLogonID 			= -99
FROM	incLogonSync il
INNER JOIN PersonsSync ps
	ON	il.LogonID				= ps.LogonID
INNER JOIN camEmployerPersonStatus eps
	ON	eps.EmployersID			= ps.EmployersID
	AND	eps.eePersonStatusID	= ps.eePersonStatusID	
WHERE	il.mapJobsID			= @intJobsID
	AND	il.FirstLogon			= 2
	AND	eps.DisableLogonFlag	= 1			-- Enable Logon
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END



-- Update CostProcessing Table

--	Create tmpCostProc
SET @varErrorLogMsg = 'Create tmpCostProc'

CREATE TABLE #tmpCostProc(RecordPosition int identity(1,1), 
		CostProcID int, PersonsID int, eeCostFieldID int, StatusFlag tinyint, OldValue varchar(50), NewValue varchar(50))
		
SET	@intCostProcID = @intCostProcID + 100

--	Insert Into tmpCostProc for HireDate change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for HireDate change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 1, 0, pc.HireDate, ps.HireDate
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.HireDate		 	!= pc.HireDate)
		OR	(ps.HireDate		IS NULL
			AND	pc.HireDate		IS NOT NULL)
		OR	(pc.HireDate		IS NULL
			AND	ps.HireDate		IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 1				-- HireDate
	AND	(ecfc.CalculateCostFlag	> 0 
		OR ecfc.CalculateVolumeFlag > 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for HireDate change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 1, 5, pc.HireDate, ps.HireDate
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.HireDate		 	!= pc.HireDate)
		OR	(ps.HireDate		IS NULL
			AND	pc.HireDate		IS NOT NULL)
		OR	(pc.HireDate		IS NULL
			AND	ps.HireDate		IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 1				-- HireDate
	AND	(ecfc.CalculateCostFlag	<= 0 
		AND ecfc.CalculateVolumeFlag <= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	

--	Insert Into tmpCostProc for EmployersLocationID change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for EmployersLocationID change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 2, 0, pc.EmployersLocationID, ps.EmployersLocationID
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID					= pc.mapJobsID
	AND	ps.PersonsID					= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID					= ecfc.EmployersID
WHERE	ps.mapJobsID					= @intJobsID
	AND	((ps.EmployersLocationID		!= pc.EmployersLocationID)
		OR	(ps.EmployersLocationID		IS NULL
			AND	pc.EmployersLocationID	IS NOT NULL)
		OR	(pc.EmployersLocationID		IS NULL
			AND	ps.EmployersLocationID	IS NOT NULL))
	AND	ecfc.eeCostFieldID				= 2				-- EmployersLocationID
	AND	(ecfc.CalculateCostFlag			> 0 
		OR ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for EmployersLocationID change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 2, 5, pc.EmployersLocationID, ps.EmployersLocationID
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID					= pc.mapJobsID
	AND	ps.PersonsID					= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID					= ecfc.EmployersID
WHERE	ps.mapJobsID					= @intJobsID
	AND	((ps.EmployersLocationID		!= pc.EmployersLocationID)
		OR	(ps.EmployersLocationID		IS NULL
			AND	pc.EmployersLocationID	IS NOT NULL)
		OR	(pc.EmployersLocationID		IS NULL
			AND	ps.EmployersLocationID	IS NOT NULL))
	AND	ecfc.eeCostFieldID				= 2				-- EmployersLocationID
	AND	(ecfc.CalculateCostFlag			<= 0 
		AND ecfc.CalculateVolumeFlag 	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	


--	Insert Into tmpCostProc for eeClassID change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for eeClassID change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 3, 0, pc.eeClassID, ps.eeClassID
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.eeClassID		 	!= pc.eeClassID)
		OR	(ps.eeClassID		IS NULL
			AND	pc.eeClassID	IS NOT NULL)
		OR	(pc.eeClassID		IS NULL
			AND	ps.eeClassID	IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 3				-- eeClassID
	AND	(ecfc.CalculateCostFlag	> 0 
		OR ecfc.CalculateVolumeFlag > 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for eeClassID change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 3, 5, pc.eeClassID, ps.eeClassID
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.eeClassID		 	!= pc.eeClassID)
		OR	(ps.eeClassID		IS NULL
			AND	pc.eeClassID	IS NOT NULL)
		OR	(pc.eeClassID		IS NULL
			AND	ps.eeClassID	IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 3				-- eeClassID
	AND	(ecfc.CalculateCostFlag	<= 0 
		AND ecfc.CalculateVolumeFlag <= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	


--	Insert Into tmpCostProc for DateOfBirth change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for DateOfBirth change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 4, 0, pc.DateOfBirth, ps.DateOfBirth
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.DateOfBirth		!= pc.DateOfBirth)
		OR	(ps.DateOfBirth		IS NULL
			AND	pc.DateOfBirth	IS NOT NULL)
		OR	(pc.DateOfBirth		IS NULL
			AND	ps.DateOfBirth	IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 4				-- DateOfBirth
	AND	(ecfc.CalculateCostFlag	> 0 
		OR ecfc.CalculateVolumeFlag > 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for DateOfBirth change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 4, 5, pc.DateOfBirth, ps.DateOfBirth
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.DateOfBirth	 	!= pc.DateOfBirth)
		OR	(ps.DateOfBirth		IS NULL
			AND	pc.DateOfBirth	IS NOT NULL)
		OR	(pc.DateOfBirth		IS NULL
			AND	ps.DateOfBirth	IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 4				-- DateOfBirth
	AND	(ecfc.CalculateCostFlag	<= 0 
		AND ecfc.CalculateVolumeFlag <= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	


--	Insert Into tmpCostProc for PayCycleID change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for PayCycleID change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 6, 0, pc.PayCycleID, ps.PayCycleID
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.PayCycleID			!= pc.PayCycleID)
		OR	(ps.PayCycleID		IS NULL
			AND	pc.PayCycleID	IS NOT NULL)
		OR	(pc.PayCycleID		IS NULL
			AND	ps.PayCycleID	IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 6				-- PayCycleID
	AND	(ecfc.CalculateCostFlag	> 0 
		OR ecfc.CalculateVolumeFlag > 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for PayCycleID change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 6, 5, pc.PayCycleID, ps.PayCycleID
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.PayCycleID	 		!= pc.PayCycleID)
		OR	(ps.PayCycleID		IS NULL
			AND	pc.PayCycleID	IS NOT NULL)
		OR	(pc.PayCycleID		IS NULL
			AND	ps.PayCycleID	IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 6				-- PayCycleID
	AND	(ecfc.CalculateCostFlag	<= 0 
		AND ecfc.CalculateVolumeFlag <= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	


--	Insert Into tmpCostProc for Zip change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Zip change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 7, 0, pc.Zip, ps.Zip
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.Zip				!= pc.Zip)
		OR	(ps.Zip				IS NULL
			AND	pc.Zip			IS NOT NULL)
		OR	(pc.Zip				IS NULL
			AND	ps.Zip			IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 7				-- Zip
	AND	(ecfc.CalculateCostFlag	> 0 
		OR ecfc.CalculateVolumeFlag > 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Zip change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 7, 5, pc.Zip, ps.Zip
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.Zip	 			!= pc.Zip)
		OR	(ps.Zip				IS NULL
			AND	pc.Zip			IS NOT NULL)
		OR	(pc.Zip				IS NULL
			AND	ps.Zip			IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 7				-- Zip
	AND	(ecfc.CalculateCostFlag	<= 0 
		AND ecfc.CalculateVolumeFlag <= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	


--	Insert Into tmpCostProc for State change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for State change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 8, 0, pc.State, ps.State
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.State				!= pc.State)
		OR	(ps.State			IS NULL
			AND	pc.State		IS NOT NULL)
		OR	(pc.State			IS NULL
			AND	ps.State		IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 8				-- State
	AND	(ecfc.CalculateCostFlag	> 0 
		OR ecfc.CalculateVolumeFlag > 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for State change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 8, 5, pc.State, ps.State
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID			= pc.mapJobsID
	AND	ps.PersonsID			= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID			= ecfc.EmployersID
WHERE	ps.mapJobsID			= @intJobsID
	AND	((ps.State	 			!= pc.State)
		OR	(ps.State			IS NULL
			AND	pc.State		IS NOT NULL)
		OR	(pc.State			IS NULL
			AND	ps.State		IS NOT NULL))
	AND	ecfc.eeCostFieldID		= 8				-- State
	AND	(ecfc.CalculateCostFlag	<= 0 
		AND ecfc.CalculateVolumeFlag <= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	


--	Insert Into tmpCostProc for AdjustedHireDate change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for AdjustedHireDate change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 9, 0, pc.AdjustedHireDate, ps.AdjustedHireDate
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	((ps.AdjustedHireDate		!= pc.AdjustedHireDate)
		OR	(ps.AdjustedHireDate	IS NULL
			AND	pc.AdjustedHireDate	IS NOT NULL)
		OR	(pc.AdjustedHireDate	IS NULL
			AND	ps.AdjustedHireDate	IS NOT NULL))
	AND	ecfc.eeCostFieldID			= 9				-- AdjustedHireDate
	AND	(ecfc.CalculateCostFlag		> 0 
		OR ecfc.CalculateVolumeFlag > 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for AdjustedHireDate change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 9, 5, pc.AdjustedHireDate, ps.AdjustedHireDate
FROM	PersonsSync ps
INNER JOIN PersonsCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	((ps.AdjustedHireDate	 	!= pc.AdjustedHireDate)
		OR	(ps.AdjustedHireDate	IS NULL
			AND	pc.AdjustedHireDate	IS NOT NULL)
		OR	(pc.AdjustedHireDate	IS NULL
			AND	ps.AdjustedHireDate	IS NOT NULL))
	AND	ecfc.eeCostFieldID			= 9				-- AdjustedHireDate
	AND	(ecfc.CalculateCostFlag		<= 0 
		AND ecfc.CalculateVolumeFlag <= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	
	
	

--	Update tmpCostProc with new IDs
SET @varErrorLogMsg = 'Update tmpCostProc with new IDs'

UPDATE	#tmpCostProc SET CostProcID = CostProcID + RecordPosition	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Insert Into CostProcessingSync
SET @varErrorLogMsg = 'Insert Into CostProcessingSync'

INSERT INTO CostProcessingSync 
		(mapEmployersID, mapJobsID, mapFileLoadLogID, CostProcessingRecordID, PersonsID, EmployersID, eeCostFieldID, StatusFlag, AuditLogonID, OldValue, NewValue)
SELECT 	@intEmployersID, @intJobsID, @intLoadLogID, CostProcID, PersonsID, @intCampusEmployersID, eeCostFieldID, StatusFlag, -99, OldValue, NewValue
FROM	#tmpCostProc	
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Drop table tmpCostProc
SET @varErrorLogMsg = 'Drop table tmpCostProc'

DROP TABLE #tmpCostProc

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
