CREATE PROCEDURE [stage].[sp_JobLogic_MoveIT_ActiveTasks]
(
 @intClientID  as int,
 @intJobID  as int,
 @intSystemID  as int,
 @intJobRunLogID  as int,
 @intTestMode  as int,
 @intAuditMode  as int,
 @intTrackChanges as int
)	
AS

/******************************************************************													
Purpose :	This Proc will populate the DataIO table(s) with MoveIT data													
Inputs :	intClientID, intJobID
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns :	None							
Authors :	Seamus Cunningham 05/05/2017
History:
Notes:
*******************************************************************/
DECLARE @intError int
DECLARE @varMessage varchar(255)
DECLARE @varSPName varchar(50)
Declare @varLogMsg varchar(500)
Declare @vcRegValue VARCHAR(255)
Declare @RunDate Date

BEGIN TRY		
	Set @varSPName = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
/******************************************************************
Set Run Date											
*******************************************************************/
	Set @varLogMsg = 'Set Run Date'

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue Output													

	If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 		
	Begin													
		Set @RunDate = GetDate()													
	End													
	Else													
	Begin						
		Set @runDate = Convert (DateTime, @vcRegValue)											
	End

	Select @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @runDate, 120)													

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg													

/****************************************************
Build Temp Table to get Last Run Information
*****************************************************/
	Set @varLogMsg = 'Build Temp Table to get Last Run Information'		

	Select 
		TaskID, 
		TaskLocation,
		Max(StartTime) as LastRundate, 
		DATEDIFF(MONTH,Max(StartTime), GETDATE()) as NumMonthsOld
	Into #TempLastruns
	From MoveITTaskRunHistory  (Nolock)
	where RunStatus = 'Success'
	and Cast(StartTime as Date) <= @runDate
	Group by TaskID,TaskLocation
	Order by NumMonthsOld Desc, TaskID

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/****************************************************
Build Temp Table to get Last Modified Information
*****************************************************/
	Set @varLogMsg = 'Build Temp Table to get Last Modified Information'	

	Select 
		TaskID, 
		TaskLocation,
		Max(SDLastModifiedDate) as LastModifiedDate, 
		DATEDIFF(MONTH,Max(SDLastModifiedDate), GETDATE()) as NumMonthsOld
	Into #TempLastModified
	From MoveITFolderLastModified  (Nolock)
	where Cast(SDLastModifiedDate as Date) <= @runDate
	Group by TaskID,TaskLocation
	Order by NumMonthsOld Desc, TaskID

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/****************************************************
Build Temp Table to get SDPaths
*****************************************************/
	Set @varLogMsg = 'Build Temp Table to get SDPaths'	

	SELECT 
	   S2.TaskID,
	   S2.TaskLocation,
	   STUFF((SELECT '; ' + S1.SDPath
			  FROM MoveITFolderLastModified S1
			  WHERE S1.TaskID = S2.TaskID
			  and S1.TaskLocation = S2.TaskLocation
			  and Cast(S1.SDLastModifiedDate as Date) <= @runDate
			  FOR XML PATH('')), 1, 1, '') [SDPaths]
	Into #TempSDPaths
	FROM MoveITFolderLastModified S2
	where Cast(S2.SDLastModifiedDate as Date) <= @runDate
	GROUP BY S2.TaskID, S2.TaskLocation
	ORDER BY S2.TaskID, S2.TaskLocation

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/****************************************************
Build Temp Table to get GroupNames
*****************************************************/
	Set @varLogMsg = 'Build Temp Table to get Last Modified Information'	

	SELECT 
	   S2.TaskID,
	   S2.TaskLocation,
	   STUFF((SELECT '; ' + S1.GroupName
			  FROM MoveITTaskGroups S1
			  WHERE S1.TaskID = S2.TaskID
			  and S1.TaskLocation = S2.TaskLocation
			  FOR XML PATH('')), 1, 1, '') [GroupNames]
	Into #TempGroupNames
	FROM MoveITTaskGroups S2
	GROUP BY S2.TaskID, S2.TaskLocation
	ORDER BY S2.TaskID, S2.TaskLocation

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/****************************************************
Build Temp Table to get Task First Report Date 
*****************************************************/
	Set @varLogMsg = 'Build Temp Table to get Last Modified Information'	

	Select 
		TaskID, 
		TaskLocation,
		Max(FirstReportDate) as FirstReportDate, 
		DATEDIFF(MONTH,Max(FirstReportDate), GETDATE()) as NumMonthsOld
	Into #TempFirstReportDate
	From MoveITTaskFirstReportDate  (Nolock)
	Where mapErrorCode is null
	Group by TaskID,TaskLocation
	Order by NumMonthsOld Desc, TaskID

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/****************************************************
Load report data form stage tables to DataIO
*****************************************************/
	Set @varLogMsg = 'Load Report Data to DataIO'

	INSERT INTO DataIOGeneric_MoveIT
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,mapRecordType
		,KeyField1
		,KeyField2
		,KeyField3
		,Field1
		,Field2
		,Field3
		,Field4
		,Field5
		,Field6
		,Field7
		,Field8
		,Field9
	)
	Select Distinct 
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'D',
		T.TaskID, 
		T.TaskLocation, 
		T.TaskName, 
		T.TaskID,	
		T.TaskLocation, 
		T.TaskName, 
		T.TaskActive,
		Case 
			when LR.LastRundate is not null then 'TaskLastRunDate'
			when LM.LastModifiedDate is not null then 'FolderLastModifiedDate'
		Else 'TaskCreatedDate' End as DateUsed, 

		isNull(isNull(LR.LastRundate,LM.LastModifiedDate),FR.FirstReportDate) as LastRundate, 
		isNull(isNull(LR.NumMonthsOld, LM.NumMonthsOld),FR.NumMonthsOld) as NumMonthsOld,

		P.SDPaths,
		G.GroupNames

	From MoveITTasks T 	

	Left Join #TempLastruns LR
		On T.TaskID = LR.TaskID  
		and T.TaskLocation = LR.TaskLocation  

	Left Join #TempLastModified LM
		On T.TaskID = LM.TaskID  
		and T.TaskLocation = LM.TaskLocation  

	Left Join #TempSDPaths P
		On T.TaskID = P.TaskID  
		and T.TaskLocation = P.TaskLocation  

	Left Join #TempGroupNames G
		On T.TaskID = G.TaskID  
		and T.TaskLocation = G.TaskLocation  

	Left Join #TempFirstReportDate FR
		On T.TaskID = FR.TaskID  
		and T.TaskLocation = FR.TaskLocation  

	Where T.TaskActive = 1
	and Cast(mapLoadDate as Date) = @RunDate
	Order by NumMonthsOld Desc, T.TaskID

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/****************************************************
	Drop Temp Table 
	*****************************************************/
	Drop Table #TempLastruns
	Drop Table #TempLastModified
	Drop Table #TempSDPaths
	Drop Table #TempGroupNames
	Drop Table #TempFirstReportDate

END TRY													

BEGIN CATCH													
	--Get the SP Name	
	SELECT @varSPName = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)									

	-- Store the Error Message in the var													
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)													

	--This will Raise the Error with the SP Name :: Error Message Set Above													
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')													

/*************************************************************************													
Log Error and Conclude Job Logging to mapDataProcessorMonitor													
*************************************************************************/													
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0													
	RAISERROR(@varMessage, 16, 1)			

END CATCH