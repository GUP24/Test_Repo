CREATE PROCEDURE STAGE.task_PersonProfileProcessing
	@EmployersID int

AS

/********************************************************************************
FOR:		Task Procedure for Person Profile Processing Job
CAMPUS VERSION: [6.6]
DATE CREATED:	[5/20/2005]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
07/06/2006	Richard Collins		* Added Filter to prevent processing PPP records for
								Mapper during demo load
								* Added code to mark PPP records without
								salary eligibility  - TD 6033/Release 7.33729
							
09/28/2006	Richard Collins		* Corrected issue with Deadlocking on PPP with Mapper inbound job
								and the code to mark PPP records without salary eligibility 
								- TD #6033/Release 7.33730
03/02/2007	Subhash				Queries modified to improve the process
06/19/2008	Carlis				Added @EmployersID parameter to exclude anything from client running in Mapper
********************************************************************************/

SET NOCOUNT ON

DECLARE @varInboundJobState as varchar(255)
DECLARE @varMapperLogonID as varchar(255)

DECLARE @varUpdatePPPFlag as varchar(100)
DECLARE @varUpdatePPPEventsID as varchar(100)

Declare @RecCnt varchar(10)
Declare @cmd varchar(500)
Create table #tblPPPRecords(RecordID int, PersonsID int, EmployersID int, AuditLogonID int)

-- Mark PPP records as Processed with Custom Flag
-- If no Salary eligibility is configured 

SELECT 	@varUpdatePPPFlag = ISNULL([SettingValue],'')
FROM	MapperSettings
WHERE	[SettingName] = 'PPP_UpdateSQL_ProcessFlag'
AND		[Active]  = 1

SELECT 	@varUpdatePPPEventsID = ISNULL([SettingValue],'')
FROM	MapperSettings
WHERE	[SettingName] = 'PPP_UpdateSQL_EventID'
AND		[Active]  = 1

-- Get Settings for Mapper AuditLogonID and Mapper Database
SELECT 	@varMapperLogonID = SettingValue
FROM 	MapperSettings
WHERE	[SettingName] = 'PPP_MapperAuditLogonID'
AND		[Active]  = 1

-- Execute PPP mark if all custom MapperSettings are present
IF(@EmployersID = -1)  
	BEGIN  
		update  ppp 
		set		processflag = @varUpdatePPPFlag 
		from	personprofileprocessing ppp 
		where	eeeventsid = @varUpdatePPPEventsID 
				and not exists (select * from products where employersid = ppp.employersid and salaryeligibilityflag <> 0) 
				and not exists (select * from options where employersid = ppp.employersid and salaryeligibilityflag <> 0) 
				and not exists (select * from nextyearproducts where employersid = ppp.employersid and salaryeligibilityflag <> 0) 
				and not exists (select * from nextyearoptions where employersid = ppp.employersid and salaryeligibilityflag <> 0) 
				and ProcessFlag = 0  
	END



-- Determine Mapper Job Inbound state
-- This will establish Mapper's current state with regard to 
-- running an inbound job


SELECT 	@varInboundJobState = Lower(SettingValue)
FROM 	MapperSettings
WHERE	[SettingName] = 'PPP_InboundJobState'
AND		[Active]  = 1


-- Process all available PPP if no Mapper Inbound Job
-- State is set or it is set to All PPP
-- This will pull all unprocessed PPP (UI and Mapper)

IF(ISNULL(@varInboundJobState,'all') = 'all')
	BEGIN
		Insert Into #tblPPPRecords(RecordID, PersonsID, EmployersID, AuditLogonID)
		SELECT RecordID, PersonsID, EmployersID, AuditLogonID
		FROM PersonProfileProcessing 
		WHERE ProcessFlag = 0
		Order By AuditLogonID desc

		GOTO PPP_Complete
	END
ELSE
	BEGIN
	
		-- If any parameters are missing then run all PPP
		IF(ISNULL(@varMapperLogonID,'') = '')
		BEGIN
				Insert Into #tblPPPRecords(RecordID, PersonsID, EmployersID, AuditLogonID)
				SELECT RecordID, PersonsID, EmployersID, AuditLogonID
				FROM PersonProfileProcessing 
				WHERE [ProcessFlag] = 0 
				Order By AuditLogonID Desc
				
				GOTO PPP_Complete
		END
		
		
		-- Check for the proper InboundJobState to determine
		-- How to process Mapper PPP.
		
		
		-- Process PPP for UI and PPP for those clients without an inbound Mapper 
		-- job running at the time of the task
		IF(@varInboundJobState = 'client')
			BEGIN
			
				Insert Into #tblPPPRecords(RecordID, PersonsID, EmployersID, AuditLogonID)
				SELECT 	PPP.RecordID, PPP.PersonsID, PPP.EmployersID, PPP.AuditLogonID
				FROM 	PersonProfileProcessing PPP
				WHERE 	PPP.[ProcessFlag] = 0 AND 
						(PPP.[AuditLogonID] != @varMapperLogonID OR 
							(PPP.[AuditLogonID] = @varMapperLogonID AND PPP.[EmployersID] != @EmployersID))
				Order By AuditLogonID Desc
				
				GOTO PPP_Complete
			END
			
			-- Process PPP for mapper only if No inbound jobs
			-- are currently processing
			IF(@varInboundJobState = 'no inbound job')
				BEGIN

					Insert Into #tblPPPRecords(RecordID, PersonsID, EmployersID, AuditLogonID)
					SELECT 	PPP.RecordID, PPP.PersonsID, PPP.EmployersID, PPP.AuditLogonID
					FROM 	PersonProfileProcessing PPP
					WHERE 	PPP.[ProcessFlag] = 0 
							AND @EmployersID = -1
					Order By AuditLogonID Desc

					GOTO PPP_Complete
				END
			
			-- Process no PPP for Mapper or UI
			-- (method to stop PPP without changing CampusTask)
			
			IF(@varInboundJobState = 'halt all ppp')
				BEGIN
					Insert Into #tblPPPRecords(RecordID, PersonsID, EmployersID, AuditLogonID)
					SELECT 	PPP.RecordID, PPP.PersonsID, PPP.EmployersID, PPP.AuditLogonID
					FROM 	PersonProfileProcessing PPP
					WHERE 	0 = 1
					
					GOTO PPP_Complete
				END
				
			-- Process PPP for UI only
			-- (useful for multiple large Mapper Inbound Loads during off cycle processing)
			IF(@varInboundJobState = 'halt mapper ppp')
				BEGIN
					Insert Into #tblPPPRecords(RecordID, PersonsID, EmployersID, AuditLogonID)
					SELECT 	PPP.RecordID, PPP.PersonsID, PPP.EmployersID, PPP.AuditLogonID
					FROM 	PersonProfileProcessing PPP
					WHERE 	PPP.[ProcessFlag] = 0
							AND  	PPP.[AuditLogonID] != @varMapperLogonID
					Order By PPP.AuditLogonID Desc	

					GOTO PPP_Complete
				END	
				
			
	END

PPP_Complete:

Select @RecCnt = ProcessValue From CampusProcessValues Where ProcessID = 1

set @cmd = 'Select Distinct * from (
select Top '+@RecCnt+' PersonsID, EmployersID
		From #tblPPPRecords
) AS Temp'

Exec (@cmd)

Drop table #tblPPPRecords

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

