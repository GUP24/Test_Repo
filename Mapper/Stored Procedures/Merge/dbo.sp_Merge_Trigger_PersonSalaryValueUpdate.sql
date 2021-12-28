CREATE PROCEDURE stage.sp_Merge_Trigger_PersonSalaryValueUpdate
	(
	@intEmployersID			as int, 
	@intJobsID 				as int,
	@intLoadLogID			as int,
	@intCampusEmployersID	as int,
	@intCostProcID			as int
	)

AS


/******************************************************************
Purpose :	This proc will mimic the Trg_PersonSalaryValue_Update logic

Inputs  :   mapEmployersID
			mapJobsID
			mapFileLoadLogID
			CampusEmployersID
			max(CostProcessingRecordID)
		
Returns :   None

Authors	:	Bobby Viall			Created:	04/24/2009

History:				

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

EXEC 	sp_Merge_Trigger_PersonSalaryValueUpdate 	@intEmployersID, 
													@intJobsID,
													@intLoadLogID,
													@intCampusEmployersID,
													@intCostProcID

*******************************************************************/

DECLARE	@bError				bit
DECLARE	@varSPName			varchar(255)
DECLARE	@varMessage			varchar(255)
DECLARE	@varErrorLogMsg		varchar(255)
DECLARE	@intMaxCostProcID	int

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

--	PersonSalaryValue Update Logic

									
-- Insert Into PPP, change in Salary value
SET @varErrorLogMsg = 'Insert Into PPP, change in Salary value'

INSERT INTO	PersonProfileProcessingSync
		(mapEmployersID, mapJobsID, mapFileLoadLogID, PersonsID, EmployersID, eeEventsID, OldValue, NewValue, EventDate, ProcessFlag, AuditLogonID) 
SELECT	@intEmployersID, @intJobsID, @intLoadLogID, ps.PersonsID, @intCampusEmployersID, 84, 0, 0, GetDate(), 0, -99
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID		= pc.mapJobsID
	AND	ps.PersonsID		= pc.PersonsID
LEFT JOIN PersonProfileProcessingSync ppp	
	ON	ppp.PersonsID		= ps.PersonsID
	AND ppp.eeEventsID 		= 84
	AND	ppp.ProcessFlag 	= 0
WHERE	ps.mapJobsID		= @intJobsID
	AND	(	(pc.Salary1Value != ps.Salary1Value AND pc.Salary1Value >= 0 AND ps.Salary1Value >= 0) 
		OR	(pc.Salary2Value != ps.Salary2Value AND pc.Salary2Value >= 0 AND ps.Salary2Value >= 0) 
		OR	(pc.Salary3Value != ps.Salary3Value AND pc.Salary3Value >= 0 AND ps.Salary3Value >= 0) 
		OR	(pc.Salary4Value != ps.Salary4Value AND pc.Salary4Value >= 0 AND ps.Salary4Value >= 0) 
		OR	(pc.Salary5Value != ps.Salary5Value AND pc.Salary5Value >= 0 AND ps.Salary5Value >= 0) 
		OR	(pc.Salary6Value != ps.Salary6Value AND pc.Salary6Value >= 0 AND ps.Salary6Value >= 0) 
		OR	(pc.Salary7Value != ps.Salary7Value AND pc.Salary7Value >= 0 AND ps.Salary7Value >= 0)	)
	AND	ppp.PersonsID		IS NULL
	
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

-- Retrieve max(CostProcessingRecordID)
SET @varErrorLogMsg = 'Retrieve max(CostProcessingRecordID)'
SELECT	@intMaxCostProcID = max(CostProcessingRecordID) FROM CostProcessingSync
IF	@intCostProcID <= @intMaxCostProcID				-- if CP records have been added...
	BEGIN
		SET	@intCostProcID = @intMaxCostProcID + 1	-- increase beginning ID to compensate
	END


--	Insert Into tmpCostProc for Salary1Value change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary1Value change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 11, 0, pc.Salary1Value, ps.Salary1Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary1Value		!= pc.Salary1Value)
		OR	(	ps.Salary1Value		IS NULL
			AND	pc.Salary1Value		IS NOT NULL)
		OR	(	pc.Salary1Value		IS NULL
			AND	ps.Salary1Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 11			-- Salary1Value
	AND	(	ecfc.CalculateCostFlag		> 0 
		OR 	ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary1Value change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 11, 5, pc.Salary1Value, ps.Salary1Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary1Value		!= pc.Salary1Value)
		OR	(	ps.Salary1Value		IS NULL
			AND	pc.Salary1Value		IS NOT NULL)
		OR	(	pc.Salary1Value		IS NULL
			AND	ps.Salary1Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 11			-- Salary1Value
	AND	(	ecfc.CalculateCostFlag		<= 0 
		OR 	ecfc.CalculateVolumeFlag	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	

--	Insert Into tmpCostProc for Salary2Value change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary2Value change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 12, 0, pc.Salary2Value, ps.Salary2Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary2Value		!= pc.Salary2Value)
		OR	(	ps.Salary2Value		IS NULL
			AND	pc.Salary2Value		IS NOT NULL)
		OR	(	pc.Salary2Value		IS NULL
			AND	ps.Salary2Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 12			-- Salary2Value
	AND	(	ecfc.CalculateCostFlag		> 0 
		OR 	ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary2Value change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 12, 5, pc.Salary2Value, ps.Salary2Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary2Value		!= pc.Salary2Value)
		OR	(	ps.Salary2Value		IS NULL
			AND	pc.Salary2Value		IS NOT NULL)
		OR	(	pc.Salary2Value		IS NULL
			AND	ps.Salary2Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 12			-- Salary2Value
	AND	(	ecfc.CalculateCostFlag		<= 0 
		OR 	ecfc.CalculateVolumeFlag	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Insert Into tmpCostProc for Salary3Value change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary3Value change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 13, 0, pc.Salary3Value, ps.Salary3Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary3Value		!= pc.Salary3Value)
		OR	(	ps.Salary3Value		IS NULL
			AND	pc.Salary3Value		IS NOT NULL)
		OR	(	pc.Salary3Value		IS NULL
			AND	ps.Salary3Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 13			-- Salary3Value
	AND	(	ecfc.CalculateCostFlag		> 0 
		OR 	ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary1Value change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 13, 5, pc.Salary3Value, ps.Salary3Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary3Value		!= pc.Salary3Value)
		OR	(	ps.Salary3Value		IS NULL
			AND	pc.Salary3Value		IS NOT NULL)
		OR	(	pc.Salary3Value		IS NULL
			AND	ps.Salary3Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 13			-- Salary3Value
	AND	(	ecfc.CalculateCostFlag		<= 0 
		OR 	ecfc.CalculateVolumeFlag	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END


--	Insert Into tmpCostProc for Salary4Value change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary4Value change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 14, 0, pc.Salary4Value, ps.Salary4Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary4Value		!= pc.Salary4Value)
		OR	(	ps.Salary4Value		IS NULL
			AND	pc.Salary4Value		IS NOT NULL)
		OR	(	pc.Salary4Value		IS NULL
			AND	ps.Salary4Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 14			-- Salary4Value
	AND	(	ecfc.CalculateCostFlag		> 0 
		OR 	ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary1Value change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 14, 5, pc.Salary4Value, ps.Salary4Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary4Value		!= pc.Salary4Value)
		OR	(	ps.Salary4Value		IS NULL
			AND	pc.Salary4Value		IS NOT NULL)
		OR	(	pc.Salary4Value		IS NULL
			AND	ps.Salary4Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 14			-- Salary4Value
	AND	(	ecfc.CalculateCostFlag		<= 0 
		OR 	ecfc.CalculateVolumeFlag	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END	


--	Insert Into tmpCostProc for Salary5Value change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary5Value change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 15, 0, pc.Salary5Value, ps.Salary5Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary5Value		!= pc.Salary5Value)
		OR	(	ps.Salary5Value		IS NULL
			AND	pc.Salary5Value		IS NOT NULL)
		OR	(	pc.Salary5Value		IS NULL
			AND	ps.Salary5Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 15			-- Salary5Value
	AND	(	ecfc.CalculateCostFlag		> 0 
		OR 	ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary5Value change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 15, 5, pc.Salary5Value, ps.Salary5Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary5Value		!= pc.Salary5Value)
		OR	(	ps.Salary5Value		IS NULL
			AND	pc.Salary5Value		IS NOT NULL)
		OR	(	pc.Salary5Value		IS NULL
			AND	ps.Salary5Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 15			-- Salary5Value
	AND	(	ecfc.CalculateCostFlag		<= 0 
		OR 	ecfc.CalculateVolumeFlag	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END		


--	Insert Into tmpCostProc for Salary6Value change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary6Value change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 16, 0, pc.Salary6Value, ps.Salary6Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary6Value		!= pc.Salary6Value)
		OR	(	ps.Salary6Value		IS NULL
			AND	pc.Salary6Value		IS NOT NULL)
		OR	(	pc.Salary6Value		IS NULL
			AND	ps.Salary6Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 16			-- Salary6Value
	AND	(	ecfc.CalculateCostFlag		> 0 
		OR 	ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary6Value change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 16, 5, pc.Salary6Value, ps.Salary6Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary6Value		!= pc.Salary6Value)
		OR	(	ps.Salary6Value		IS NULL
			AND	pc.Salary6Value		IS NOT NULL)
		OR	(	pc.Salary6Value		IS NULL
			AND	ps.Salary6Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 16			-- Salary6Value
	AND	(	ecfc.CalculateCostFlag		<= 0 
		OR 	ecfc.CalculateVolumeFlag	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END			


--	Insert Into tmpCostProc for Salary7Value change
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary7Value change, StatusFlag = 0'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 17, 0, pc.Salary7Value, ps.Salary7Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary7Value		!= pc.Salary7Value)
		OR	(	ps.Salary7Value		IS NULL
			AND	pc.Salary7Value		IS NOT NULL)
		OR	(	pc.Salary7Value		IS NULL
			AND	ps.Salary7Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 17			-- Salary7Value
	AND	(	ecfc.CalculateCostFlag		> 0 
		OR 	ecfc.CalculateVolumeFlag 	> 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
	
SET @varErrorLogMsg = 'Insert Into tmpCostProc for Salary7Value change, StatusFlag = 5'
INSERT INTO #tmpCostProc 
		(CostProcID, PersonsID, eeCostFieldID, StatusFlag, OldValue, NewValue)
SELECT 	@intCostProcID, ps.PersonsID, 17, 5, pc.Salary7Value, ps.Salary7Value
FROM	PersonSalaryValueSync ps
INNER JOIN PersonSalaryValueCampus pc
	ON	ps.mapJobsID				= pc.mapJobsID
	AND	ps.PersonsID				= pc.PersonsID
INNER JOIN camEmployersCostFieldConfig ecfc
	ON	ps.EmployersID				= ecfc.EmployersID
WHERE	ps.mapJobsID				= @intJobsID
	AND	(	(ps.Salary7Value		!= pc.Salary7Value)
		OR	(	ps.Salary7Value		IS NULL
			AND	pc.Salary7Value		IS NOT NULL)
		OR	(	pc.Salary7Value		IS NULL
			AND	ps.Salary7Value		IS NOT NULL)	)
	AND	ecfc.eeCostFieldID			= 17			-- Salary7Value
	AND	(	ecfc.CalculateCostFlag		<= 0 
		OR 	ecfc.CalculateVolumeFlag	<= 0)
	
IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END		


/*
--	Insert Into tmpPPPInsert for Salary change

--	Create tmpPPPInsert
SET @varErrorLogMsg = 'Create tmpPPPInsert'
CREATE TABLE #tmpPPPInsert(PersonsID int, EmployersID int, SalaryTypeID int, 
		OldValue decimal(18,2), NewValue decimal(18,2), ProcessOrder int identity(1,1))

IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

--	Insert Into tmpPPPInsert from tmpCostProc
SET @varErrorLogMsg = 'Insert Into tmpPPPInsert from tmpCostProc'
INSERT INTO #tmpPPPInsert
		(PersonsID, EmployersID, SalaryTypeID, OldValue, NewValue)
SELECT	PersonsID, @intCampusEmployersID, eeCostFieldID, OldValue, NewValue)	
FROM	#tmpCostProc

IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END

--	Update PersonProfileProcessingSync from tmpPPPInsert
SET @varErrorLogMsg = 'Update PersonProfileProcessingSync from tmpPPPInsert'
UPDATE	ppp
SET		OldValue		= 0,
		NewValue		= 0,
		EventDate		= GetDate(),
		AuditLogonID	= -99
FROM	#tmpPPPInsert tmp
INNER JOIN PersonProfileProcessingSync ppp	
	ON	ppp.PersonsID	= tmp.PersonsID
	AND ppp.eeEventsID 	= 84
	AND	ppp.ProcessFlag	= 0

IF @@ERROR != 0 
	BEGIN
		SET @bError	= 1
		GOTO ERRORHANDLER
	END
*/

--	Update PersonProfileProcessingSync from tmpCostProc
SET @varErrorLogMsg = 'Update PersonProfileProcessingSync from tmpCostProc'
UPDATE	ppp
SET		OldValue		= 0,
		NewValue		= 0,
		EventDate		= GetDate(),
		AuditLogonID	= -99
FROM	#tmpCostProc tmp
INNER JOIN PersonProfileProcessingSync ppp	
	ON	ppp.PersonsID	= tmp.PersonsID
	AND	ppp.mapJobsID	= @intJobsID
	AND ppp.eeEventsID 	= 84
	AND	ppp.ProcessFlag	= 0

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
