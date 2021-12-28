create procedure stage.sp_BATL_Archive_ESO  
	(  
		@intClientID		int,  
		@intJobID			int,  
		@intSystemID		int,  
		@intDirectionFlag   int,  
		@intPrintSQLOnly    int = 0  
	)  
  
AS  
  
  
/******************************************************************  
Purpose : This procedure will archive the DataIOESO table
  
Inputs  :   mapClientID  
			mapJobID  
			mapSystemID  
			mapDirectionFlag  
    
Returns :   None  
  
Authors :	Bobby Viall				03/17/2011

History :	

Notes	:  
  
*******************************************************************/  
  
DECLARE @intError				int  
DECLARE @varMessage				varchar(2000)  
DECLARE @varSPName				varchar(100)  
  
DECLARE @varLogMsg				varchar(500)  
DECLARE @vcRegValue				varchar(255)  
DECLARE @intJobRunLogID			int  
  
DECLARE @intTestMode			int  
  
DECLARE @varTermedChangedFlag	char(5)


SET  @varSPName = 'sp_BATL_Archive_ESO'  
  
SET  @varLogMsg = 'Beginning sp_BATL_Archive_ESO'  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
  
BEGIN TRY
	SET  @varLogMsg = 'Get CurrentJobRunLogID'  

	EXEC sp_mapGetDBRegValue	@intClientID,   
								@intJobID,   
								'CurrentJobRunLogID',  
								@vcRegValue OUTPUT  
	     
	SET  @intJobRunLogID = @vcRegValue  

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
	 

	SET  @varLogMsg = 'Get TestMode flag'  

	SELECT	@intTestMode	= TestMode  
	FROM	mapJobsPrefs   
	WHERE	mapJobsID		= @intJobID  

	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  


	IF @intTestMode = 0  
		BEGIN  
			SET  @varLogMsg = 'Starting Archive for Table: DataIOESO '  
			EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


			/******************************************************************************************  
				Update the Archive table with the most Current Data in the Historic Archive Table  
			******************************************************************************************/  

			DELETE 
			FROM	ArchiveDataIOESO
			WHERE	mapJobID			= @intJobID
				AND	mapDirectionFlag	= @intDirectionFlag
				
			INSERT INTO ArchiveDataIOESO
				SELECT	* 
				FROM	ArchiveDataIOESOHistory
				WHERE	mapJobID			= @intJobID
					AND mapDirectionFlag	= @intDirectionFlag
					AND mapArchiveIsCurrent	= 1


			/**********************************************************************************  
				Create a Temporary Table and join the Current DataSet with the Archive DataSet  
			**********************************************************************************/  

			CREATE TABLE #AllRecords   
				(  
					CurrentDataIORecordID bigint,  
					ArchiveDataIORecordID bigint,  
					Match bit  
				)

			--Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table  
			INSERT INTO	#AllRecords
				SELECT	A.mapRecordID,
						B.mapRecordID,
						Match	=	CASE 
										WHEN (	ISNULL(A.[mapRecordType],'')						= ISNULL(B.[mapRecordType],'') 
											AND ISNULL(A.[mapActionCode],'')						= ISNULL(B.[mapActionCode],'') 
											AND ISNULL(A.[ClientGroupID],'')						= ISNULL(B.[ClientGroupID],'') 
											AND ISNULL(A.[ClientKey],'')							= ISNULL(B.[ClientKey],'') 
											AND ISNULL(A.[SubscriberID],'')							= ISNULL(B.[SubscriberID],'') 
											AND ISNULL(A.[MemberID],'')								= ISNULL(B.[MemberID],'')
											AND ISNULL(A.[PolicyNumber],'')							= ISNULL(B.[mapRecordType],'')
											AND ISNULL(A.[Division],'')								= ISNULL(B.[Division],'')
											AND ISNULL(A.[Service],'')								= ISNULL(B.[Service],'')
											AND ISNULL(A.[Event],'')								= ISNULL(B.[Event],'')
											AND ISNULL(A.[Class],'')								= ISNULL(B.[Class],'')
											AND ISNULL(A.[SSN],'')									= ISNULL(B.[SSN],'')
											AND ISNULL(A.[SSNType],'')								= ISNULL(B.[SSNType],'')
											AND ISNULL(A.[Location],'')								= ISNULL(B.[Location],'')
											AND ISNULL(A.[EmployeeID],'')							= ISNULL(B.[EmployeeID],'')
											AND ISNULL(A.[FirstName],'')							= ISNULL(B.[FirstName],'')
											AND ISNULL(A.[MiddleInitial],'')						= ISNULL(B.[MiddleInitial],'')
											AND ISNULL(A.[LastName],'')								= ISNULL(B.[LastName],'')
											AND ISNULL(A.[Prefix],'')								= ISNULL(B.[Prefix],'')
											AND ISNULL(A.[Suffix],'')								= ISNULL(B.[Suffix],'')
											AND ISNULL(A.[HomePhone],'')							= ISNULL(B.[HomePhone],'')
											AND ISNULL(A.[WorkPhone],'')							= ISNULL(B.[WorkPhone],'')
											AND ISNULL(A.[StreetAddress1],'')						= ISNULL(B.[StreetAddress1],'')
											AND ISNULL(A.[StreetAddress2],'')						= ISNULL(B.[StreetAddress2],'')
											AND ISNULL(A.[City],'')									= ISNULL(B.[City],'')
											AND ISNULL(A.[State],'')								= ISNULL(B.[State],'')
											AND ISNULL(A.[ZipCode],'')								= ISNULL(B.[ZipCode],'')
											AND ISNULL(A.[Country],'')								= ISNULL(B.[Country],'')
											AND ISNULL(A.[Gender],'')								= ISNULL(B.[Gender],'')
											AND ISNULL(A.[Email],'')								= ISNULL(B.[Email],'')
											AND ISNULL(A.[BirthDate],'')							= ISNULL(B.[BirthDate],'')
											AND ISNULL(A.[HireDate],'')								= ISNULL(B.[HireDate],'')
											AND ISNULL(A.[TerminationDate],'')						= ISNULL(B.[TerminationDate],'')
											AND ISNULL(A.[TerminationReason],'')					= ISNULL(B.[TerminationReason],'')
											AND ISNULL(A.[Salary],'')								= ISNULL(B.[Salary],'')
											AND ISNULL(A.[SalaryMode],'')							= ISNULL(B.[SalaryMode],'')
											AND ISNULL(A.[Bonus],'')								= ISNULL(B.[Bonus],'')
											AND ISNULL(A.[EmployeeBasicLIFECoverage],'')			= ISNULL(B.[EmployeeBasicLIFECoverage],'')
											AND ISNULL(A.[EmployeeBasicLIFEUwtCoverage],'')			= ISNULL(B.[EmployeeBasicLIFEUwtCoverage],'')
											AND ISNULL(A.[EmployeeBasicLIFEEffectiveDate],'')		= ISNULL(B.[EmployeeBasicLIFEEffectiveDate],'')
											AND ISNULL(A.[EmployeeBasicLIFELossofCoverageDate],'')	= ISNULL(B.[EmployeeBasicLIFELossofCoverageDate],'')
											AND ISNULL(A.[EmployeeBasicLIFECurrentFactor],'')		= ISNULL(B.[EmployeeBasicLIFECurrentFactor],'')
											AND ISNULL(A.[EmployeeBasicLIFERequestedFactor],'')		= ISNULL(B.[EmployeeBasicLIFERequestedFactor],'')
											AND ISNULL(A.[EmployeeBasicLIFEUnderwrittenFactor],'')	= ISNULL(B.[EmployeeBasicLIFEUnderwrittenFactor],'')
											AND ISNULL(A.[EmployeeVolLIFEUwtCoverage],'')			= ISNULL(B.[EmployeeVolLIFEUwtCoverage],'')
											AND ISNULL(A.[EmployeeVolLIFECurrentElection],'')		= ISNULL(B.[EmployeeVolLIFECurrentElection],'')
											AND ISNULL(A.[EmployeeVolLIFERequestedElection],'')		= ISNULL(B.[EmployeeVolLIFERequestedElection],'')
											AND ISNULL(A.[EmployeeVolLIFEEffectiveDate],'')			= ISNULL(B.[EmployeeVolLIFEEffectiveDate],'')
											AND ISNULL(A.[EmployeeVolLIFELossofCoverageDate],'')	= ISNULL(B.[EmployeeVolLIFELossofCoverageDate],'')
											AND ISNULL(A.[EmployeeVolLIFECurrentFactor],'')			= ISNULL(B.[EmployeeVolLIFECurrentFactor],'')
											AND ISNULL(A.[EmployeeVolLIFERequestedFactor],'')		= ISNULL(B.[EmployeeVolLIFERequestedFactor],'')
											AND ISNULL(A.[EmployeeVolLIFEUnderwrittenFactor],'')	= ISNULL(B.[EmployeeVolLIFEUnderwrittenFactor],'')
											AND ISNULL(A.[EmployeeBasicADDUwtCoverage],'')			= ISNULL(B.[EmployeeBasicADDUwtCoverage],'')
											AND ISNULL(A.[EmployeeBasicADDCoverage],'')				= ISNULL(B.[EmployeeBasicADDCoverage],'')
											AND ISNULL(A.[EmployeeBasicADDEffectiveDate],'')		= ISNULL(B.[EmployeeBasicADDEffectiveDate],'')
											AND ISNULL(A.[EmployeeBasicADDLossofCoverageDate],'')	= ISNULL(B.[EmployeeBasicADDLossofCoverageDate],'')
											AND ISNULL(A.[EmployeeBasicADDCurrentFactor],'')		= ISNULL(B.[EmployeeBasicADDCurrentFactor],'')
											AND ISNULL(A.[EmployeeBasicADDRequestedFactor],'')		= ISNULL(B.[EmployeeBasicADDRequestedFactor],'')
											AND ISNULL(A.[EmployeeBasicADDUnderwrittenFactor],'')	= ISNULL(B.[EmployeeBasicADDUnderwrittenFactor],'')
											AND ISNULL(A.[EmployeeVolADDUwtCoverage],'')			= ISNULL(B.[EmployeeVolADDUwtCoverage],'')
											AND ISNULL(A.[EmployeeVolADDCurrentElection],'')		= ISNULL(B.[EmployeeVolADDCurrentElection],'')
											AND ISNULL(A.[EmployeeVolADDRequestedElection],'')		= ISNULL(B.[EmployeeVolADDRequestedElection],'')
											AND ISNULL(A.[EmployeeVolADDEffectiveDate],'')			= ISNULL(B.[EmployeeVolADDEffectiveDate],'')
											AND ISNULL(A.[EmployeeVolADDLossOfCoverageDate],'')		= ISNULL(B.[EmployeeVolADDLossOfCoverageDate],'')
											AND ISNULL(A.[EmployeeVolADDCurrentFactor],'')			= ISNULL(B.[EmployeeVolADDCurrentFactor],'')
											AND ISNULL(A.[EmployeeVolADDRequestedFactor],'')		= ISNULL(B.[EmployeeVolADDRequestedFactor],'')
											AND ISNULL(A.[EmployeeVolADDUnderwrittenFactor],'')		= ISNULL(B.[EmployeeVolADDUnderwrittenFactor],'')
											AND ISNULL(A.[EmployeeBasicSTDCoverage],'')				= ISNULL(B.[EmployeeBasicSTDCoverage],'')
											AND ISNULL(A.[EmployeeBasicSTDUwtCoverage],'')			= ISNULL(B.[EmployeeBasicSTDUwtCoverage],'')
											AND ISNULL(A.[EmployeeBasicSTDEffectiveDate],'')		= ISNULL(B.[EmployeeBasicSTDEffectiveDate],'')
											AND ISNULL(A.[EmployeeBasicSTDLossOfCoverageDate],'')	= ISNULL(B.[EmployeeBasicSTDLossOfCoverageDate],'')
											AND ISNULL(A.[EmployeeBasicSTDCurrentFactor],'')		= ISNULL(B.[EmployeeBasicSTDCurrentFactor],'')
											AND ISNULL(A.[EmployeeBasicSTDRequestedFactor],'')		= ISNULL(B.[EmployeeBasicSTDRequestedFactor],'')
											AND ISNULL(A.[EmployeeBasicSTDUnderwrittenFactor],'')	= ISNULL(B.[EmployeeBasicSTDUnderwrittenFactor],'')
											AND ISNULL(A.[EmployeeVolSTDUwtCoverage],'')			= ISNULL(B.[EmployeeVolSTDUwtCoverage],'')
											AND ISNULL(A.[EmployeeVolSTDCurrentElection],'')		= ISNULL(B.[EmployeeVolSTDCurrentElection],'')
											AND ISNULL(A.[EmployeeVolSTDRequestedElection],'')		= ISNULL(B.[EmployeeVolSTDRequestedElection],'')
											AND ISNULL(A.[EmployeeVolSTDEffectiveDate],'')			= ISNULL(B.[EmployeeVolSTDEffectiveDate],'')
											AND ISNULL(A.[EmployeeVolSTDLossOfCoverageDate],'')		= ISNULL(B.[EmployeeVolSTDLossOfCoverageDate],'')
											AND ISNULL(A.[EmployeeVolSTDCurrentFactor],'')			= ISNULL(B.[EmployeeVolSTDCurrentFactor],'')
											AND ISNULL(A.[EmployeeVolSTDRequestedFactor],'')		= ISNULL(B.[EmployeeVolSTDRequestedFactor],'')
											AND ISNULL(A.[EmployeeVolSTDUnderwrittenFactor],'')		= ISNULL(B.[EmployeeVolSTDUnderwrittenFactor],'')
											AND ISNULL(A.[EmployeeBasicLTDCoverage],'')				= ISNULL(B.[EmployeeBasicLTDCoverage],'')
											AND ISNULL(A.[EmployeeBasicLTDUwtCoverage],'')			= ISNULL(B.[EmployeeBasicLTDUwtCoverage],'')
											AND ISNULL(A.[EmployeeBasicLTDEffectiveDate],'')		= ISNULL(B.[EmployeeBasicLTDEffectiveDate],'')
											AND ISNULL(A.[EmployeeBasicLTDLossOfCoverageDate],'')	= ISNULL(B.[EmployeeBasicLTDLossOfCoverageDate],'')
											AND ISNULL(A.[EmployeeBasicLTDCurrentFactor],'')		= ISNULL(B.[EmployeeBasicLTDCurrentFactor],'')
											AND ISNULL(A.[EmployeeBasicLTDRequestedFactor],'')		= ISNULL(B.[EmployeeBasicLTDRequestedFactor],'')
											AND ISNULL(A.[EmployeeBasicLTDUnderwrittenFactor],'')	= ISNULL(B.[EmployeeBasicLTDUnderwrittenFactor],'')
											AND ISNULL(A.[EmployeeVolLTDUwtCoverage],'')			= ISNULL(B.[EmployeeVolLTDUwtCoverage],'')
											AND ISNULL(A.[EmployeeVolLTDCurrentElection],'')		= ISNULL(B.[EmployeeVolLTDCurrentElection],'')
											AND ISNULL(A.[EmployeeVolLTDRequestedElection],'')		= ISNULL(B.[EmployeeVolLTDRequestedElection],'')
											AND ISNULL(A.[EmployeeVolLTDEffectiveDate],'')			= ISNULL(B.[EmployeeVolLTDEffectiveDate],'')
											AND ISNULL(A.[EmployeeVolLTDLossOfCoverageDate],'')		= ISNULL(B.[EmployeeVolLTDLossOfCoverageDate],'')
											AND ISNULL(A.[EmployeeVolLTDCurrentFactor],'')			= ISNULL(B.[EmployeeVolLTDCurrentFactor],'')
											AND ISNULL(A.[EmployeeVolLTDRequestedFactor],'')		= ISNULL(B.[EmployeeVolLTDRequestedFactor],'')
											AND ISNULL(A.[EmployeeVolLTDUnderwrittenFactor],'')		= ISNULL(B.[EmployeeVolLTDUnderwrittenFactor],'')
											AND ISNULL(A.[SpouseVolLIFEUwtCoverage],'')				= ISNULL(B.[SpouseVolLIFEUwtCoverage],'')
											AND ISNULL(A.[SpouseVolLIFECurrentElection],'')			= ISNULL(B.[SpouseVolLIFECurrentElection],'')
											AND ISNULL(A.[SpouseVolLIFERequestedElection],'')		= ISNULL(B.[SpouseVolLIFERequestedElection],'')
											AND ISNULL(A.[SpouseVolLIFEEffectiveDate],'')			= ISNULL(B.[SpouseVolLIFEEffectiveDate],'')
											AND ISNULL(A.[SpouseVolLIFELossOfCoverageDate],'')		= ISNULL(B.[SpouseVolLIFELossOfCoverageDate],'')
											AND ISNULL(A.[SpouseVolADDUwtCoverage],'')				= ISNULL(B.[SpouseVolADDUwtCoverage],'')
											AND ISNULL(A.[SpouseVolADDCurrentElection],'')			= ISNULL(B.[SpouseVolADDCurrentElection],'')
											AND ISNULL(A.[SpouseVolADDRequestedElection],'')		= ISNULL(B.[SpouseVolADDRequestedElection],'')
											AND ISNULL(A.[SpouseVolADDEffectiveDate],'')			= ISNULL(B.[SpouseVolADDEffectiveDate],'')
											AND ISNULL(A.[SpouseVolADDLossOfCoverageDate],'')		= ISNULL(B.[SpouseVolADDLossOfCoverageDate],'')
											AND ISNULL(A.[ChildVolLIFEUwtCoverage],'')				= ISNULL(B.[ChildVolLIFEUwtCoverage],'')
											AND ISNULL(A.[ChildVolLIFECurrentElection],'')			= ISNULL(B.[ChildVolLIFECurrentElection],'')
											AND ISNULL(A.[ChildVolLIFERequestedElection],'')		= ISNULL(B.[ChildVolLIFERequestedElection],'')
											AND ISNULL(A.[ChildVolLIFEEffectiveDate],'')			= ISNULL(B.[ChildVolLIFEEffectiveDate],'')
											AND ISNULL(A.[ChildVolLIFELossOfCoverageDate],'')		= ISNULL(B.[ChildVolLIFELossOfCoverageDate],'')
											AND ISNULL(A.[ChildVolADDUwtCoverage],'')				= ISNULL(B.[ChildVolADDUwtCoverage],'')
											AND ISNULL(A.[ChildVolADDCurrentElection],'')			= ISNULL(B.[ChildVolADDCurrentElection],'')
											AND ISNULL(A.[ChildVolADDRequestedElection],'')			= ISNULL(B.[ChildVolADDRequestedElection],'')
											AND ISNULL(A.[ChildVolADDEffectiveDate],'')				= ISNULL(B.[ChildVolADDEffectiveDate],'')
											AND ISNULL(A.[ChildVolADDLossOfCoverageDate],'')		= ISNULL(B.[ChildVolADDLossOfCoverageDate],'')
											AND ISNULL(A.[MiscField1],'')							= ISNULL(B.[MiscField1],'')
											AND ISNULL(A.[MiscField2],'')							= ISNULL(B.[MiscField2],'')
											AND ISNULL(A.[MiscField3],'')							= ISNULL(B.[MiscField3],'')
											AND ISNULL(A.[MiscField4],'')							= ISNULL(B.[MiscField4],'')
											AND ISNULL(A.[MiscField5],'')							= ISNULL(B.[MiscField5],'')
											AND ISNULL(A.[MiscField6],'')							= ISNULL(B.[MiscField6],'')
											AND ISNULL(A.[MiscField7],'')							= ISNULL(B.[MiscField7],'')
											AND ISNULL(A.[MiscField8],'')							= ISNULL(B.[MiscField8],'')
											AND ISNULL(A.[MiscField9],'')							= ISNULL(B.[MiscField9],'')
											AND ISNULL(A.[MiscField10],'')							= ISNULL(B.[MiscField10],'')
											AND ISNULL(A.[MiscField11],'')							= ISNULL(B.[MiscField11],'')
											AND ISNULL(A.[MiscField12],'')							= ISNULL(B.[MiscField12],'')
											AND ISNULL(A.[MiscField13],'')							= ISNULL(B.[MiscField13],'')
											AND ISNULL(A.[MiscField14],'')							= ISNULL(B.[MiscField14],'')
											AND ISNULL(A.[MiscField15],'')							= ISNULL(B.[MiscField15],'')
											AND ISNULL(A.[MiscField16],'')							= ISNULL(B.[MiscField16],'')
											AND ISNULL(A.[MiscField17],'')							= ISNULL(B.[MiscField17],'')
											AND ISNULL(A.[MiscField18],'')							= ISNULL(B.[MiscField18],'')
											AND ISNULL(A.[MiscField19],'')							= ISNULL(B.[MiscField19],'')
											AND ISNULL(A.[MiscField20],'')							= ISNULL(B.[MiscField20],'')
											AND ISNULL(A.[MiscField21],'')							= ISNULL(B.[MiscField21],'')
											AND ISNULL(A.[MiscField22],'')							= ISNULL(B.[MiscField22],'')
											AND ISNULL(A.[MiscField23],'')							= ISNULL(B.[MiscField23],'')
											AND ISNULL(A.[MiscField24],'')							= ISNULL(B.[MiscField24],'')
											AND ISNULL(A.[MiscField25],'')							= ISNULL(B.[MiscField25],'')
											AND ISNULL(A.[MiscField26],'')							= ISNULL(B.[MiscField26],'')
											AND ISNULL(A.[MiscField27],'')							= ISNULL(B.[MiscField27],'')
											AND ISNULL(A.[MiscField28],'')							= ISNULL(B.[MiscField28],'')
											AND ISNULL(A.[MiscField29],'')							= ISNULL(B.[MiscField29],'')
											AND ISNULL(A.[MiscField30],'')							= ISNULL(B.[MiscField30],'')
											AND ISNULL(A.[MiscField31],'')							= ISNULL(B.[MiscField31],'')
											AND ISNULL(A.[MiscField32],'')							= ISNULL(B.[MiscField32],'')
											AND ISNULL(A.[MiscField33],'')							= ISNULL(B.[MiscField33],'')
											AND ISNULL(A.[MiscField34],'')							= ISNULL(B.[MiscField34],'')
											AND ISNULL(A.[MiscField35],'')							= ISNULL(B.[MiscField35],'')
											AND ISNULL(A.[MiscField36],'')							= ISNULL(B.[MiscField36],'')
											AND ISNULL(A.[MiscField37],'')							= ISNULL(B.[MiscField37],'')
											AND ISNULL(A.[MiscField38],'')							= ISNULL(B.[MiscField38],'')
											AND ISNULL(A.[MiscField39],'')							= ISNULL(B.[MiscField39],'')
											AND ISNULL(A.[MiscField40],'')							= ISNULL(B.[MiscField40],'')
											AND ISNULL(A.[MiscField41],'')							= ISNULL(B.[MiscField41],'')
											AND ISNULL(A.[MiscField42],'')							= ISNULL(B.[MiscField42],'')
											AND ISNULL(A.[MiscField43],'')							= ISNULL(B.[MiscField43],'')
											AND ISNULL(A.[MiscField44],'')							= ISNULL(B.[MiscField44],'')
											AND ISNULL(A.[MiscField45],'')							= ISNULL(B.[MiscField45],'')
											AND ISNULL(A.[MiscField46],'')							= ISNULL(B.[MiscField46],'')
											AND ISNULL(A.[MiscField47],'')							= ISNULL(B.[MiscField47],'')
											AND ISNULL(A.[MiscField48],'')							= ISNULL(B.[MiscField48],'')
											AND ISNULL(A.[MiscField49],'')							= ISNULL(B.[MiscField49],'')
											AND ISNULL(A.[MiscField50],'')							= ISNULL(B.[MiscField50],'')
											AND ISNULL(A.[MiscField51],'')							= ISNULL(B.[MiscField51],'')
											AND ISNULL(A.[MiscField52],'')							= ISNULL(B.[MiscField52],'')
											AND ISNULL(A.[MiscField53],'')							= ISNULL(B.[MiscField53],'')
											AND ISNULL(A.[MiscField54],'')							= ISNULL(B.[MiscField54],'')
											AND ISNULL(A.[MiscField55],'')							= ISNULL(B.[MiscField55],'')
											AND ISNULL(A.[MiscField56],'')							= ISNULL(B.[MiscField56],'')
											AND ISNULL(A.[MiscField57],'')							= ISNULL(B.[MiscField57],'')
											AND ISNULL(A.[MiscField58],'')							= ISNULL(B.[MiscField58],'')
											AND ISNULL(A.[MiscField59],'')							= ISNULL(B.[MiscField59],'')
											AND ISNULL(A.[MiscField60],'')							= ISNULL(B.[MiscField60],'')
											AND ISNULL(A.[MiscField61],'')							= ISNULL(B.[MiscField61],'')
											AND ISNULL(A.[MiscField62],'')							= ISNULL(B.[MiscField62],'')
											AND ISNULL(A.[MiscField63],'')							= ISNULL(B.[MiscField63],'')
											AND ISNULL(A.[MiscField64],'')							= ISNULL(B.[MiscField64],'')
											AND ISNULL(A.[MiscField65],'')							= ISNULL(B.[MiscField65],'')
											AND ISNULL(A.[MiscField66],'')							= ISNULL(B.[MiscField66],'')
											AND ISNULL(A.[MiscField67],'')							= ISNULL(B.[MiscField67],'')
											AND ISNULL(A.[MiscField68],'')							= ISNULL(B.[MiscField68],'')
											AND ISNULL(A.[MiscField69],'')							= ISNULL(B.[MiscField69],'')
											AND ISNULL(A.[MiscField70],'')							= ISNULL(B.[MiscField70],'')
											AND ISNULL(A.[MiscField71],'')							= ISNULL(B.[MiscField71],'')
											AND ISNULL(A.[MiscField72],'')							= ISNULL(B.[MiscField72],'')
											AND ISNULL(A.[MiscField73],'')							= ISNULL(B.[MiscField73],'')
											AND ISNULL(A.[MiscField74],'')							= ISNULL(B.[MiscField74],'')
											AND ISNULL(A.[MiscField75],'')							= ISNULL(B.[MiscField75],'')
											AND ISNULL(A.[MiscField76],'')							= ISNULL(B.[MiscField76],'')
											AND ISNULL(A.[MiscField77],'')							= ISNULL(B.[MiscField77],'')
											AND ISNULL(A.[MiscField78],'')							= ISNULL(B.[MiscField78],'')
											AND ISNULL(A.[MiscField79],'')							= ISNULL(B.[MiscField79],'')
											AND ISNULL(A.[MiscField80],'')							= ISNULL(B.[MiscField80],'')
											AND ISNULL(A.[MiscField81],'')							= ISNULL(B.[MiscField81],'')
											AND ISNULL(A.[MiscField82],'')							= ISNULL(B.[MiscField82],'')
											AND ISNULL(A.[MiscField83],'')							= ISNULL(B.[MiscField83],'')
											AND ISNULL(A.[MiscField84],'')							= ISNULL(B.[MiscField84],'')
											AND ISNULL(A.[MiscField85],'')							= ISNULL(B.[MiscField85],'')
											AND ISNULL(A.[MiscField86],'')							= ISNULL(B.[MiscField86],'')
											AND ISNULL(A.[MiscField87],'')							= ISNULL(B.[MiscField87],'')
											AND ISNULL(A.[MiscField88],'')							= ISNULL(B.[MiscField88],'')
											AND ISNULL(A.[MiscField89],'')							= ISNULL(B.[MiscField89],'')
											AND ISNULL(A.[MiscField90],'')							= ISNULL(B.[MiscField90],'')
											AND ISNULL(A.[MiscField91],'')							= ISNULL(B.[MiscField91],'')
											AND ISNULL(A.[MiscField92],'')							= ISNULL(B.[MiscField92],'')
											AND ISNULL(A.[MiscField93],'')							= ISNULL(B.[MiscField93],'')
											AND ISNULL(A.[MiscField94],'')							= ISNULL(B.[MiscField94],'')
											AND ISNULL(A.[MiscField95],'')							= ISNULL(B.[MiscField95],'')
											AND ISNULL(A.[MiscField96],'')							= ISNULL(B.[MiscField96],'')
											AND ISNULL(A.[MiscField97],'')							= ISNULL(B.[MiscField97],'')
											AND ISNULL(A.[MiscField98],'')							= ISNULL(B.[MiscField98],'')
											AND ISNULL(A.[MiscField99],'')							= ISNULL(B.[MiscField99],'')
											AND ISNULL(A.[MiscField100],'')							= ISNULL(B.[MiscField100],'')
											AND ISNULL(A.[MiscField101],'')							= ISNULL(B.[MiscField101],'')
											AND ISNULL(A.[MiscField102],'')							= ISNULL(B.[MiscField102],'')
											AND ISNULL(A.[MiscField103],'')							= ISNULL(B.[MiscField103],'')
											AND ISNULL(A.[MiscField104],'')							= ISNULL(B.[MiscField104],'')
											AND ISNULL(A.[MiscField105],'')							= ISNULL(B.[MiscField105],'')
											AND ISNULL(A.[MiscField106],'')							= ISNULL(B.[MiscField106],'')
											AND ISNULL(A.[MiscField107],'')							= ISNULL(B.[MiscField107],'')
											AND ISNULL(A.[MiscField108],'')							= ISNULL(B.[MiscField108],'')
											AND ISNULL(A.[MiscField109],'')							= ISNULL(B.[MiscField109],'')
											AND ISNULL(A.[MiscField110],'')							= ISNULL(B.[MiscField110],'')
											AND ISNULL(A.[MiscField111],'')							= ISNULL(B.[MiscField111],'')
											AND ISNULL(A.[MiscField112],'')							= ISNULL(B.[MiscField112],'')
											AND ISNULL(A.[MiscField113],'')							= ISNULL(B.[MiscField113],'')
											AND ISNULL(A.[MiscField114],'')							= ISNULL(B.[MiscField114],'')
											AND ISNULL(A.[MiscField115],'')							= ISNULL(B.[MiscField115],'')
											AND ISNULL(A.[MiscField116],'')							= ISNULL(B.[MiscField116],'')
											AND ISNULL(A.[MiscField117],'')							= ISNULL(B.[MiscField117],'')
											AND ISNULL(A.[MiscField118],'')							= ISNULL(B.[MiscField118],'')
											AND ISNULL(A.[MiscField119],'')							= ISNULL(B.[MiscField119],'')
											AND ISNULL(A.[MiscField120],'')							= ISNULL(B.[MiscField120],'')
											AND ISNULL(A.[MiscField121],'')							= ISNULL(B.[MiscField121],'')
											AND ISNULL(A.[MiscField122],'')							= ISNULL(B.[MiscField122],'')
											AND ISNULL(A.[MiscField123],'')							= ISNULL(B.[MiscField123],'')
											AND ISNULL(A.[MiscField124],'')							= ISNULL(B.[MiscField124],'')
											AND ISNULL(A.[MiscField125],'')							= ISNULL(B.[MiscField125],'')
											AND ISNULL(A.[MiscField126],'')							= ISNULL(B.[MiscField126],'')
											AND ISNULL(A.[MiscField127],'')							= ISNULL(B.[MiscField127],'')
											AND ISNULL(A.[MiscField128],'')							= ISNULL(B.[MiscField128],'')
											AND ISNULL(A.[MiscField129],'')							= ISNULL(B.[MiscField129],'')
											AND ISNULL(A.[MiscField130],'')							= ISNULL(B.[MiscField130],'')
											AND ISNULL(A.[MiscField131],'')							= ISNULL(B.[MiscField131],'')
											AND ISNULL(A.[MiscField132],'')							= ISNULL(B.[MiscField132],'')
											AND ISNULL(A.[MiscField133],'')							= ISNULL(B.[MiscField133],'')
											AND ISNULL(A.[MiscField134],'')							= ISNULL(B.[MiscField134],'')
											AND ISNULL(A.[MiscField135],'')							= ISNULL(B.[MiscField135],'')
											AND ISNULL(A.[MiscField136],'')							= ISNULL(B.[MiscField136],'')
											AND ISNULL(A.[MiscField137],'')							= ISNULL(B.[MiscField137],'')
											AND ISNULL(A.[MiscField138],'')							= ISNULL(B.[MiscField138],'')
											AND ISNULL(A.[MiscField139],'')							= ISNULL(B.[MiscField139],'')
											AND ISNULL(A.[MiscField140],'')							= ISNULL(B.[MiscField140],'')
											AND ISNULL(A.[MiscField141],'')							= ISNULL(B.[MiscField141],'')
											AND ISNULL(A.[MiscField142],'')							= ISNULL(B.[MiscField142],'')
											AND ISNULL(A.[MiscField143],'')							= ISNULL(B.[MiscField143],'')
											AND ISNULL(A.[MiscField144],'')							= ISNULL(B.[MiscField144],'')
											AND ISNULL(A.[MiscField145],'')							= ISNULL(B.[MiscField145],'')
											AND ISNULL(A.[MiscField146],'')							= ISNULL(B.[MiscField146],'')
											AND ISNULL(A.[MiscField147],'')							= ISNULL(B.[MiscField147],'')
											AND ISNULL(A.[MiscField148],'')							= ISNULL(B.[MiscField148],'')
											AND ISNULL(A.[MiscField149],'')							= ISNULL(B.[MiscField149],'')
											AND ISNULL(A.[MiscField150],'')							= ISNULL(B.[MiscField150],'')
											AND ISNULL(A.[MiscField151],'')							= ISNULL(B.[MiscField151],'')
											AND ISNULL(A.[MiscField152],'')							= ISNULL(B.[MiscField152],'')
											AND ISNULL(A.[MiscField153],'')							= ISNULL(B.[MiscField153],'')
											AND ISNULL(A.[MiscField154],'')							= ISNULL(B.[MiscField154],'')
											AND ISNULL(A.[MiscField155],'')							= ISNULL(B.[MiscField155],'')
											AND ISNULL(A.[MiscField156],'')							= ISNULL(B.[MiscField156],'')
											AND ISNULL(A.[MiscField157],'')							= ISNULL(B.[MiscField157],'')
											AND ISNULL(A.[MiscField158],'')							= ISNULL(B.[MiscField158],'')
											AND ISNULL(A.[MiscField159],'')							= ISNULL(B.[MiscField159],'')
											AND ISNULL(A.[MiscField160],'')							= ISNULL(B.[MiscField160],'')
											AND ISNULL(A.[MiscField161],'')							= ISNULL(B.[MiscField161],'')
											AND ISNULL(A.[MiscField162],'')							= ISNULL(B.[MiscField162],'')
											AND ISNULL(A.[MiscField163],'')							= ISNULL(B.[MiscField163],'')
											AND ISNULL(A.[MiscField164],'')							= ISNULL(B.[MiscField164],'')
											AND ISNULL(A.[MiscField165],'')							= ISNULL(B.[MiscField165],'')
											AND ISNULL(A.[BenefitID],'')							= ISNULL(B.[BenefitID],'')
											AND ISNULL(A.[PlanID],'')								= ISNULL(B.[PlanID],'')
											AND ISNULL(A.[TierID],'')								= ISNULL(B.[TierID],'')
											AND ISNULL(A.[MemberStatusCode],'')						= ISNULL(B.[MemberStatusCode],'')
											AND ISNULL(A.[ClassCode],'')							= ISNULL(B.[ClassCode],'')
											AND ISNULL(A.[MaritalStatusCode],'')					= ISNULL(B.[MaritalStatusCode],'')
											AND ISNULL(A.[LocationCode],'')							= ISNULL(B.[LocationCode],'')
											AND ISNULL(A.[BAFFClassID],'')							= ISNULL(B.[BAFFClassID],'')
											AND ISNULL(A.[ProcessOrder],'')							= ISNULL(B.[ProcessOrder],'')
											AND ISNULL(A.[IncludeInFile],'')						= ISNULL(B.[IncludeInFile],'')
											AND ISNULL(A.[ArchiveData],'')							= ISNULL(B.[ArchiveData],'')
											AND ISNULL(A.[ErrorFlag],'')							= ISNULL(B.[ErrorFlag],'')
											AND ISNULL(A.[ActionFlag],'')							= ISNULL(B.[ActionFlag],'')
											AND ISNULL(A.[ActionFlag2],'')							= ISNULL(B.[ActionFlag2],'')
											AND ISNULL(A.[ActionFlag3],'')							= ISNULL(B.[ActionFlag3],'')
											AND ISNULL(A.[ActionFlag4],'')							= ISNULL(B.[ActionFlag4],'')
											AND ISNULL(A.[ActionFlag5],'')							= ISNULL(B.[ActionFlag5],'')
											AND ISNULL(A.[ActionFlag6],'')							= ISNULL(B.[ActionFlag6],'')
											AND ISNULL(A.[ActionFlag7],'')							= ISNULL(B.[ActionFlag7],'')
											AND ISNULL(A.[ActionFlag8],'')							= ISNULL(B.[ActionFlag8],'')
											AND ISNULL(A.[ActionFlag9],'')							= ISNULL(B.[ActionFlag9],'')
											AND ISNULL(A.[ErrorFlag2],'')							= ISNULL(B.[ErrorFlag2],'')
											AND ISNULL(A.[ErrorFlag3],'')							= ISNULL(B.[ErrorFlag3],'')
											AND ISNULL(A.[ErrorFlag4],'')							= ISNULL(B.[ErrorFlag4],'')
											AND ISNULL(A.[ErrorFlag5],'')							= ISNULL(B.[ErrorFlag5],'')
											AND ISNULL(A.[ErrorFlag6],'')							= ISNULL(B.[ErrorFlag6],'')
											AND ISNULL(A.[ErrorFlag7],'')							= ISNULL(B.[ErrorFlag7],'')
											AND ISNULL(A.[ErrorFlag8],'')							= ISNULL(B.[ErrorFlag8],'')
											AND ISNULL(A.[ErrorFlag9],'')							= ISNULL(B.[ErrorFlag9],'')	)
										THEN 1 
										ELSE 0 
									END  
				FROM	DataIOESO AS A 
				FULL OUTER JOIN  ArchiveDataIOESO AS B  
					ON	ISNULL(A.[MemberID],'')							= ISNULL(B.[MemberID],'') 
					AND ISNULL(A.[mapDirectionFlag], @intDirectionFlag)	= @intDirectionFlag
					AND ISNULL(B.[mapDirectionFlag], @intDirectionFlag)	= @intDirectionFlag
					AND ISNULL(A.[mapJobId], @intJobID)					= @intJobID
					AND ISNULL(B.[mapJobId], @intJobID)					= @intJobID
				WHERE	ISNULL(A.[mapDirectionFlag], @intDirectionFlag) = @intDirectionFlag
					AND ISNULL(B.[mapDirectionFlag], @intDirectionFlag)	= @intDirectionFlag
					AND ISNULL(A.[mapJobId], @intJobID)					= @intJobID
					AND ISNULL(B.[mapJobId], @intJobID)					= @intJobID


			/**********************************************************************************  
				Perform the Updates to the History Table  
			**********************************************************************************/
			DECLARE @varSQLUpdateDeletes VARCHAR(8000)  
			DECLARE @varSQLUpdateChanges VARCHAR(8000)  
			DECLARE @varSQLUpDateNoChange VARCHAR(8000)  
			DECLARE @varSQLInsertNewChanged VARCHAR(8000)  
			DECLARE @varSQLSelectNewChanged VARCHAR(8000)  
			DECLARE @varFieldSelectList VARCHAR(8000)  
			DECLARE @varFieldInsertList VARCHAR(8000)  

			SET @varSQLUpdateDeletes=NULL  
			SET @varSQLUpdateChanges=NULL  
			SET @varSQLUpDateNoChange=NULL  
			SET @varSQLInsertNewChanged=NULL  
			SET @varSQLSelectNewChanged=NULL  
			SET @varFieldSelectList=NULL  
			SET @varFieldInsertList=NULL  

			--Update Deletes  
			UPDATE	H
			SET		H.mapArchiveEndDate		= GetDate(),
					H.mapArchiveIsDeleted	= 1,
					H.mapArchiveIsCurrent	= 0,
					H.mapArchiveDeleteLogID	= @intJobRunLogID
			FROM	ArchiveDataIOESOHistory H    
			INNER JOIN #AllRecords A 
				ON	H.mapRecordId = A.ArchiveDataIORecordID  
			WHERE	A.ArchiveDataIORecordID IS NOT NULL 
				AND A.CurrentDataIORecordID IS NULL  

			--Update Changes  
			UPDATE	H
			SET		H.mapArchiveEndDate		= GetDate(),
					H.mapArchiveIsCurrent	= 0 
			FROM	ArchiveDataIOESOHistory H    
			INNER JOIN #AllRecords A 
				ON	H.mapRecordId			= A.ArchiveDataIORecordID  
			WHERE	A.ArchiveDataIORecordID IS NOT NULL 
				AND A.CurrentDataIORecordID IS NOT NULL 
				AND A.Match					= 0  

			--Update No Change  
			UPDATE	H
			SET		H.mapArchiveEndLogID	= @intJobRunLogID
			FROM	ArchiveDataIOESOHistory H    
			INNER JOIN #AllRecords A 
				ON	H.mapRecordId			= A.ArchiveDataIORecordID  
			WHERE	A.ArchiveDataIORecordID IS NOT NULL 
				AND A.CurrentDataIORecordID IS NOT NULL 
				AND A.Match					= 1  

			-- New/Changed Records Inserts  
			INSERT INTO	ArchiveDataIOESOHistory
					(mapArchiveBeginDate, mapJobID, mapJobRunLogID, mapArchiveBeginLogID, mapArchiveEndLogID, mapArchiveIsCurrent,
					mapArchiveIsDeleted, mapDirectionFlag, mapSystemID, mapClientID, mapErrorCode, mapRecordType, mapActionCode,
					ClientGroupID, ClientKey, SubscriberID, MemberID, PolicyNumber, Division, Service, Event, Class, SSN, SSNType,
					Location, EmployeeID, FirstName, MiddleInitial, LastName, Prefix, Suffix, HomePhone, WorkPhone, StreetAddress1,
					StreetAddress2, City, State, ZipCode, Country, Gender, Email, BirthDate, HireDate, TerminationDate, TerminationReason,
					Salary, SalaryMode, Bonus, EmployeeBasicLIFECoverage, EmployeeBasicLIFEUwtCoverage, EmployeeBasicLIFEEffectiveDate, 
					EmployeeBasicLIFELossofCoverageDate, EmployeeBasicLIFECurrentFactor, EmployeeBasicLIFERequestedFactor,
					EmployeeBasicLIFEUnderwrittenFactor, EmployeeVolLIFEUwtCoverage, EmployeeVolLIFECurrentElection, 
					EmployeeVolLIFERequestedElection, EmployeeVolLIFEEffectiveDate, EmployeeVolLIFELossofCoverageDate, 
					EmployeeVolLIFECurrentFactor, EmployeeVolLIFERequestedFactor, EmployeeVolLIFEUnderwrittenFactor,
					EmployeeBasicADDUwtCoverage, EmployeeBasicADDCoverage, EmployeeBasicADDEffectiveDate, EmployeeBasicADDLossofCoverageDate,
					EmployeeBasicADDCurrentFactor, EmployeeBasicADDRequestedFactor, EmployeeBasicADDUnderwrittenFactor, 
					EmployeeVolADDUwtCoverage, EmployeeVolADDCurrentElection, EmployeeVolADDRequestedElection, EmployeeVolADDEffectiveDate, 
					EmployeeVolADDLossOfCoverageDate, EmployeeVolADDCurrentFactor, EmployeeVolADDRequestedFactor, 
					EmployeeVolADDUnderwrittenFactor, EmployeeBasicSTDCoverage, EmployeeBasicSTDUwtCoverage, EmployeeBasicSTDEffectiveDate,
					EmployeeBasicSTDLossOfCoverageDate, EmployeeBasicSTDCurrentFactor, EmployeeBasicSTDRequestedFactor, 
					EmployeeBasicSTDUnderwrittenFactor, EmployeeVolSTDUwtCoverage, EmployeeVolSTDCurrentElection, 
					EmployeeVolSTDRequestedElection, EmployeeVolSTDEffectiveDate, EmployeeVolSTDLossOfCoverageDate, 
					EmployeeVolSTDCurrentFactor, EmployeeVolSTDRequestedFactor, EmployeeVolSTDUnderwrittenFactor, EmployeeBasicLTDCoverage,
					EmployeeBasicLTDUwtCoverage, EmployeeBasicLTDEffectiveDate, EmployeeBasicLTDLossOfCoverageDate, 
					EmployeeBasicLTDCurrentFactor, EmployeeBasicLTDRequestedFactor, EmployeeBasicLTDUnderwrittenFactor, 
					EmployeeVolLTDUwtCoverage, EmployeeVolLTDCurrentElection, EmployeeVolLTDRequestedElection, EmployeeVolLTDEffectiveDate,
					EmployeeVolLTDLossOfCoverageDate, EmployeeVolLTDCurrentFactor, EmployeeVolLTDRequestedFactor, 
					EmployeeVolLTDUnderwrittenFactor, SpouseVolLIFEUwtCoverage, SpouseVolLIFECurrentElection, SpouseVolLIFERequestedElection,
					SpouseVolLIFEEffectiveDate, SpouseVolLIFELossOfCoverageDate, SpouseVolADDUwtCoverage, SpouseVolADDCurrentElection,
					SpouseVolADDRequestedElection, SpouseVolADDEffectiveDate, SpouseVolADDLossOfCoverageDate, ChildVolLIFEUwtCoverage, 
					ChildVolLIFECurrentElection, ChildVolLIFERequestedElection, ChildVolLIFEEffectiveDate, ChildVolLIFELossOfCoverageDate,
					ChildVolADDUwtCoverage, ChildVolADDCurrentElection, ChildVolADDRequestedElection, ChildVolADDEffectiveDate, 
					ChildVolADDLossOfCoverageDate, MiscField1, MiscField2, MiscField3, MiscField4, MiscField5, MiscField6, MiscField7,
					MiscField8, MiscField9, MiscField10, MiscField11, MiscField12, MiscField13, MiscField14, MiscField15, MiscField16,
					MiscField17, MiscField18, MiscField19, MiscField20, MiscField21, MiscField22, MiscField23, MiscField24, MiscField25,
					MiscField26, MiscField27, MiscField28, MiscField29, MiscField30, MiscField31, MiscField32, MiscField33, MiscField34,
					MiscField35, MiscField36, MiscField37, MiscField38, MiscField39, MiscField40, MiscField41, MiscField42, MiscField43,
					MiscField44, MiscField45, MiscField46, MiscField47, MiscField48, MiscField49, MiscField50, MiscField51, MiscField52,
					MiscField53, MiscField54, MiscField55, MiscField56, MiscField57, MiscField58, MiscField59, MiscField60, MiscField61,
					MiscField62, MiscField63, MiscField64, MiscField65, MiscField66, MiscField67, MiscField68, MiscField69, MiscField70,
					MiscField71, MiscField72, MiscField73, MiscField74, MiscField75, MiscField76, MiscField77, MiscField78, MiscField79,
					MiscField80, MiscField81, MiscField82, MiscField83, MiscField84, MiscField85, MiscField86, MiscField87, MiscField88,
					MiscField89, MiscField90, MiscField91, MiscField92, MiscField93, MiscField94, MiscField95, MiscField96, MiscField97,
					MiscField98, MiscField99, MiscField100, MiscField101, MiscField102, MiscField103, MiscField104, MiscField105,
					MiscField106, MiscField107, MiscField108, MiscField109, MiscField110, MiscField111, MiscField112, MiscField113,
					MiscField114, MiscField115, MiscField116, MiscField117, MiscField118, MiscField119, MiscField120, MiscField121,
					MiscField122, MiscField123, MiscField124, MiscField125, MiscField126, MiscField127, MiscField128, MiscField129,
					MiscField130, MiscField131, MiscField132, MiscField133, MiscField134, MiscField135, MiscField136, MiscField137,
					MiscField138, MiscField139, MiscField140, MiscField141, MiscField142, MiscField143, MiscField144, MiscField145,
					MiscField146, MiscField147, MiscField148, MiscField149, MiscField150, MiscField151, MiscField152, MiscField153,
					MiscField154, MiscField155, MiscField156, MiscField157, MiscField158, MiscField159, MiscField160, MiscField161,
					MiscField162, MiscField163, MiscField164, MiscField165, BenefitID, PlanID, TierID, MemberStatusCode, ClassCode,
					MaritalStatusCode, LocationCode, BAFFClassID, ProcessOrder, IncludeInFile, ArchiveData, ErrorFlag, ActionFlag,
					ActionFlag2, ActionFlag3, ActionFlag4, ActionFlag5, ActionFlag6, ActionFlag7, ActionFlag8, ActionFlag9, ErrorFlag2,
					ErrorFlag3, ErrorFlag4, ErrorFlag5, ErrorFlag6, ErrorFlag7, ErrorFlag8, ErrorFlag9)
			SELECT	GetDate(), C.mapJobID, C.mapJobRunLogID, C.mapJobRunLogID, C.mapJobRunLogID, 1, 
					0, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, C.mapErrorCode, C.mapRecordType, C.mapActionCode,
					C.ClientGroupID, C.ClientKey, C.SubscriberID, C.MemberID, C.PolicyNumber, C.Division, C.Service, C.Event, C.Class, C.SSN, C.SSNType,
					C.Location, C.EmployeeID, C.FirstName, C.MiddleInitial, C.LastName, C.Prefix, C.Suffix, C.HomePhone, C.WorkPhone, C.StreetAddress1,
					C.StreetAddress2, C.City, C.State, C.ZipCode, C.Country, C.Gender, C.Email, C.BirthDate, C.HireDate, C.TerminationDate, C.TerminationReason,
					C.Salary, C.SalaryMode, C.Bonus, C.EmployeeBasicLIFECoverage, C.EmployeeBasicLIFEUwtCoverage, C.EmployeeBasicLIFEEffectiveDate, 
					C.EmployeeBasicLIFELossofCoverageDate, C.EmployeeBasicLIFECurrentFactor, C.EmployeeBasicLIFERequestedFactor,
					C.EmployeeBasicLIFEUnderwrittenFactor, C.EmployeeVolLIFEUwtCoverage, C.EmployeeVolLIFECurrentElection, 
					C.EmployeeVolLIFERequestedElection, C.EmployeeVolLIFEEffectiveDate, C.EmployeeVolLIFELossofCoverageDate, 
					C.EmployeeVolLIFECurrentFactor, C.EmployeeVolLIFERequestedFactor, C.EmployeeVolLIFEUnderwrittenFactor,
					C.EmployeeBasicADDUwtCoverage, C.EmployeeBasicADDCoverage, C.EmployeeBasicADDEffectiveDate, C.EmployeeBasicADDLossofCoverageDate,
					C.EmployeeBasicADDCurrentFactor, C.EmployeeBasicADDRequestedFactor, C.EmployeeBasicADDUnderwrittenFactor, 
					C.EmployeeVolADDUwtCoverage, C.EmployeeVolADDCurrentElection, C.EmployeeVolADDRequestedElection, C.EmployeeVolADDEffectiveDate, 
					C.EmployeeVolADDLossOfCoverageDate, C.EmployeeVolADDCurrentFactor, C.EmployeeVolADDRequestedFactor, 
					C.EmployeeVolADDUnderwrittenFactor, C.EmployeeBasicSTDCoverage, C.EmployeeBasicSTDUwtCoverage, C.EmployeeBasicSTDEffectiveDate,
					C.EmployeeBasicSTDLossOfCoverageDate, C.EmployeeBasicSTDCurrentFactor, C.EmployeeBasicSTDRequestedFactor, 
					C.EmployeeBasicSTDUnderwrittenFactor, C.EmployeeVolSTDUwtCoverage, C.EmployeeVolSTDCurrentElection, 
					C.EmployeeVolSTDRequestedElection, C.EmployeeVolSTDEffectiveDate, C.EmployeeVolSTDLossOfCoverageDate, 
					C.EmployeeVolSTDCurrentFactor, C.EmployeeVolSTDRequestedFactor, C.EmployeeVolSTDUnderwrittenFactor, C.EmployeeBasicLTDCoverage,
					C.EmployeeBasicLTDUwtCoverage, C.EmployeeBasicLTDEffectiveDate, C.EmployeeBasicLTDLossOfCoverageDate, 
					C.EmployeeBasicLTDCurrentFactor, C.EmployeeBasicLTDRequestedFactor, C.EmployeeBasicLTDUnderwrittenFactor, 
					C.EmployeeVolLTDUwtCoverage, C.EmployeeVolLTDCurrentElection, C.EmployeeVolLTDRequestedElection, C.EmployeeVolLTDEffectiveDate,
					C.EmployeeVolLTDLossOfCoverageDate, C.EmployeeVolLTDCurrentFactor, C.EmployeeVolLTDRequestedFactor, 
					C.EmployeeVolLTDUnderwrittenFactor, C.SpouseVolLIFEUwtCoverage, C.SpouseVolLIFECurrentElection, C.SpouseVolLIFERequestedElection,
					C.SpouseVolLIFEEffectiveDate, C.SpouseVolLIFELossOfCoverageDate, C.SpouseVolADDUwtCoverage, C.SpouseVolADDCurrentElection,
					C.SpouseVolADDRequestedElection, C.SpouseVolADDEffectiveDate, C.SpouseVolADDLossOfCoverageDate, C.ChildVolLIFEUwtCoverage, 
					C.ChildVolLIFECurrentElection, C.ChildVolLIFERequestedElection, C.ChildVolLIFEEffectiveDate, C.ChildVolLIFELossOfCoverageDate,
					C.ChildVolADDUwtCoverage, C.ChildVolADDCurrentElection, C.ChildVolADDRequestedElection, C.ChildVolADDEffectiveDate, 
					C.ChildVolADDLossOfCoverageDate, C.MiscField1, C.MiscField2, C.MiscField3, C.MiscField4, C.MiscField5, C.MiscField6, C.MiscField7,
					C.MiscField8, C.MiscField9, C.MiscField10, C.MiscField11, C.MiscField12, C.MiscField13, C.MiscField14, C.MiscField15, C.MiscField16,
					C.MiscField17, C.MiscField18, C.MiscField19, C.MiscField20, C.MiscField21, C.MiscField22, C.MiscField23, C.MiscField24, C.MiscField25,
					C.MiscField26, C.MiscField27, C.MiscField28, C.MiscField29, C.MiscField30, C.MiscField31, C.MiscField32, C.MiscField33, C.MiscField34,
					C.MiscField35, C.MiscField36, C.MiscField37, C.MiscField38, C.MiscField39, C.MiscField40, C.MiscField41, C.MiscField42, C.MiscField43,
					C.MiscField44, C.MiscField45, C.MiscField46, C.MiscField47, C.MiscField48, C.MiscField49, C.MiscField50, C.MiscField51, C.MiscField52,
					C.MiscField53, C.MiscField54, C.MiscField55, C.MiscField56, C.MiscField57, C.MiscField58, C.MiscField59, C.MiscField60, C.MiscField61,
					C.MiscField62, C.MiscField63, C.MiscField64, C.MiscField65, C.MiscField66, C.MiscField67, C.MiscField68, C.MiscField69, C.MiscField70,
					C.MiscField71, C.MiscField72, C.MiscField73, C.MiscField74, C.MiscField75, C.MiscField76, C.MiscField77, C.MiscField78, C.MiscField79,
					C.MiscField80, C.MiscField81, C.MiscField82, C.MiscField83, C.MiscField84, C.MiscField85, C.MiscField86, C.MiscField87, C.MiscField88,
					C.MiscField89, C.MiscField90, C.MiscField91, C.MiscField92, C.MiscField93, C.MiscField94, C.MiscField95, C.MiscField96, C.MiscField97,
					C.MiscField98, C.MiscField99, C.MiscField100, C.MiscField101, C.MiscField102, C.MiscField103, C.MiscField104, C.MiscField105,
					C.MiscField106, C.MiscField107, C.MiscField108, C.MiscField109, C.MiscField110, C.MiscField111, C.MiscField112, C.MiscField113,
					C.MiscField114, C.MiscField115, C.MiscField116, C.MiscField117, C.MiscField118, C.MiscField119, C.MiscField120, C.MiscField121,
					C.MiscField122, C.MiscField123, C.MiscField124, C.MiscField125, C.MiscField126, C.MiscField127, C.MiscField128, C.MiscField129,
					C.MiscField130, C.MiscField131, C.MiscField132, C.MiscField133, C.MiscField134, C.MiscField135, C.MiscField136, C.MiscField137,
					C.MiscField138, C.MiscField139, C.MiscField140, C.MiscField141, C.MiscField142, C.MiscField143, C.MiscField144, C.MiscField145,
					C.MiscField146, C.MiscField147, C.MiscField148, C.MiscField149, C.MiscField150, C.MiscField151, C.MiscField152, C.MiscField153,
					C.MiscField154, C.MiscField155, C.MiscField156, C.MiscField157, C.MiscField158, C.MiscField159, C.MiscField160, C.MiscField161,
					C.MiscField162, C.MiscField163, C.MiscField164, C.MiscField165, C.BenefitID, C.PlanID, C.TierID, C.MemberStatusCode, C.ClassCode,
					C.MaritalStatusCode, C.LocationCode, C.BAFFClassID, C.ProcessOrder, C.IncludeInFile, C.ArchiveData, C.ErrorFlag, C.ActionFlag,
					C.ActionFlag2, C.ActionFlag3, C.ActionFlag4, C.ActionFlag5, C.ActionFlag6, C.ActionFlag7, C.ActionFlag8, C.ActionFlag9, C.ErrorFlag2,
					C.ErrorFlag3, C.ErrorFlag4, C.ErrorFlag5, C.ErrorFlag6, C.ErrorFlag7, C.ErrorFlag8, C.ErrorFlag9
				FROM	DataIOESO C    
				INNER JOIN #AllRecords A 
					ON	C.mapRecordId = A.CurrentDataIORecordID  
				WHERE	(	A.ArchiveDataIORecordID IS NULL 
						AND A.CurrentDataIORecordID IS NOT NULL	) 
					OR	(	A.ArchiveDataIORecordID IS NOT NULL 
						AND A.CurrentDataIORecordID IS NOT NULL 
						AND A.Match					= 0	)
						
			DROP TABLE #AllRecords

			IF (@@TRANCOUNT > 0 AND @intPrintSQLOnly = 0) COMMIT TRANSACTION  

			SET  @varLogMsg = 'sp_BATL_Archive completed'  
			EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
		END
	ELSE  
		BEGIN  
			SET  @varLogMsg = 'Skip archive due to TestMode'  
			EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
		END    
  
  
END TRY  
   BEGIN CATCH  
	   IF (@@TRANCOUNT>0 AND @intPrintSQLOnly = 0) ROLLBACK TRANSACTION  
	  
		  --Get the SP Name  
	   SELECT @varSPName = OBJECT_NAME(@@PROCID)  
	  
	   -- Store the Error Message in the var  
	   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  
	     
	   --This will Raise the Error with the SP Name :: Error Message Set Above  
	   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	     
	   /*************************************************************************  
		Log Error and Conclude Job Logging to mapDataProcessorMonitor  
	   *************************************************************************/  
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
	     
	   RAISERROR(@varMessage, 16, 1)
   END CATCH;

go
dba.stagetodbo
go
