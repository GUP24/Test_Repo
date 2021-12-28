Create Procedure stage.sp_JobLogic_VBHosting_ESO_Setup (
	@intJobID as int,
	@intJobsQueueID as int)
As Begin

	/******************************************************************
	Purpose : Setups up Group Number and Filename for job run based on parameter in mapJobsQueue

	Returns :

	Authors : Sean Macklin 6-July-2015 QC#201803

	History:  Richard W Collins  1-June-2016 QC #205125
                  -- Added esoICMR population into Job Registry
	          -- Added esoCustomer population into Job Registry
	Notes:
	*******************************************************************/

	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @varSPName varchar(200)
	Declare @varMessage varchar(200)
	Declare @intJobRunLogID as Int
	Declare @Pol VarChar (8)
	Declare @Prod VarChar (9)
	Declare @LifeOnly VarChar (1)
	Declare @RestoreArchiveFromLoadLogID Int
	Declare @FTPPath varchar (255)
	Declare @FileName varchar (255)
	Declare @SubmitmapJobsID Int

	-- QC #205125

	Declare @esoICMR as varchar(255)
	Declare @esoCustomer as varchar(255)

	/*
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intJobsQueueID as int)

	SET @intJobID = 3910
	SET @intJobsQueueID = -1
	*/

	Begin Try
          Set @varSPName = 'sp_JobLogic_VBHosting_ESO_Setup'

		/******************************************************************
				  Get CurrentJobRunLogID
		*******************************************************************/

		Set @varLogMsg = 'Get CurrentJobRunLogID'


			Select @intJobRunLogID = Value
			From mapJobsRegistry
			Where mapJobsID = @intJobID
			And KeyValue = 'CurrentJobRunLogID'


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intJobRunLogID As VarChar(10))
			  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		

		/******************************************************************
			   Get Policy and Product
		*******************************************************************/
		Set @varLogMsg = 'Get Policy and Product'

		Select
			@Pol = PolicyNumber,
			@Prod = ProductGroup,
			@LifeOnly = Layout,
			@FTPPath = FTPPath,
            @FileName = FileName,
			@RestoreArchiveFromLoadLogID = GC.RestoreArchiveFromLoadLogID,
			@SubmitmapJobsID = GC.mapJobId
   		From mapJobsQueue JQ
        		Inner Join mapBFVBHostingGroupConfig GC
					  On GC.GroupConfigID = JQ.mapQueueParameterID
		Where mapJobsQueueId = @intJobsQueueID



        If @Pol Is Null
		Begin  
          Set @varLogMsg = 'Policy (' + IsNull (@Pol,'') + ') is invalid.'  
          RaisError(@varLogMsg, 16, 1)  
        End  

		Set @varLogMsg = @varLogMsg + ' - Policy: ' + @Pol + ', Product Group: ' + @Prod
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update RestoreArchiveFromLoadLogID
		*******************************************************************/

		Set @varLogMsg = 'Update RestoreArchiveFromLoadLogID'

		Update JR
			Set Value = @RestoreArchiveFromLoadLogID
		From mapJobsRegistry JR
		Where JR.mapJobsID =  @intJobID
			And JR.KeyValue = 'RestoreArchiveFromLoadLogID'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RestoreArchiveFromLoadLogID As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Submit mapJobsId
		*******************************************************************/
		Set @varLogMsg = 'Update Submit mapJobsId'

		Update JR
			Set Value = @SubmitmapJobsID
		From mapJobsRegistry JR
		Where JR.mapJobsID =  @intJobID
			And JR.KeyValue = 'SubmitmapJobsID'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@SubmitmapJobsID As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Policy ID
		*******************************************************************/
		Set @varLogMsg = 'Update Policy ID'

		Update JR
			Set Value = @Pol
		From mapJobsRegistry JR
		Where	JR.mapjobsid = @intJobID
			And JR.KeyValue = 'esoPolicyNumber'

		Set @varLogMsg = @varLogMsg + ' - ' + @Pol
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Product Group
		*******************************************************************/
		Set @varLogMsg = 'Update Product Group'

		Update JR
			Set Value = @Prod
		From mapJobsRegistry JR
		Where	JR.mapjobsid = @intJobID
			And JR.KeyValue = 'esoProductGroup'

		Set @varLogMsg = @varLogMsg + ' - ' + @Prod
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Life Only
		*******************************************************************/
		Set @varLogMsg = 'Update Life Only'

		Update JR
			Set Value = @LifeOnly
		From mapJobsRegistry JR
		Where	JR.mapjobsid = @intJobID
			And JR.KeyValue = 'esoVolLifeOnly'

		Set @varLogMsg = @varLogMsg + ' - ' + @LifeOnly
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Filename
		*******************************************************************/
		Set @varLogMsg = 'Update Filename'

		Update FC
			Set FileNamePrefix = @FileName
		From mapFileCreator FC
		Where FC.mapjobsid = @intJobId

		Set @varLogMsg = @varLogMsg + ' - ' + @FileName
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update FTP Location
		*******************************************************************/
		Set @varLogMsg = 'Update FTP Location'

		Update FTP
			Set URL = @FTPPath
		From mapJobsFTP FTP
		Where FTP.mapjobsid = @intJobId

		Set @varLogMsg = @varLogMsg + ' - ' + @FTPPath
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

      /******************************************************************
        Update esoICMR 
	-- QC #205125
      *******************************************************************/
       Set @varLogMsg = 'Update esoICMR from path'

       SELECT @esoICMR = 
	   substring 
	       (
		     URL,CHARINDEX('\\Caedat05\ESOshare\ESO\',URL,1)+24,
		     CHARINDEX('\ongoing',URL,1)-(CHARINDEX('\\Caedat05\ESOshare\ESO\',URL,1)+24)
	       ) 

      FROM  mapJobsFTP
      WHERE mapJobsID = @intJobID
      AND   CHARINDEX('\ongoing',URL,1) > 0


      Update JR
      Set Value = @esoICMR
      From mapJobsRegistry JR
      Where  JR.mapjobsid = @intJobID
      And    JR.KeyValue = 'esoICMR'

	Set @varLogMsg = @varLogMsg + ' - ' + @esoICMR
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
    	Update esoCustomer 
		-- QC #205125
*******************************************************************/
       Set @varLogMsg = 'Update esoCustomer from Group Configuration (mapBFVBHostingGroupConfig)'

       SELECT @esoCustomer = ClientName
         From mapJobsQueue JQ
         Inner Join mapBFVBHostingGroupConfig GC
  	     On GC.GroupConfigID = JQ.mapQueueParameterID
       Where mapJobsQueueId = @intJobsQueueID

       Update JR
       Set Value = @esoCustomer
       From mapJobsRegistry JR
       Where  JR.mapjobsid = @intJobID
       And JR.KeyValue = 'esoCustomer'

       Set @varLogMsg = @varLogMsg + ' - ' + @esoCustomer
	 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

	End Try

	Begin Catch

		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)
		-- Store the Error Message in the var

		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)



		--This will Raise the Error with the SP Name :: Error Message Set Above

		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')



		/*************************************************************************

		Log Error and Conclude Job Logging to mapDataProcessorMonitor

		*************************************************************************/

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
		
		RaisError (@varMessage, 16, 1)

	End Catch

End
Go

Exec dba.stagetodbo
go
