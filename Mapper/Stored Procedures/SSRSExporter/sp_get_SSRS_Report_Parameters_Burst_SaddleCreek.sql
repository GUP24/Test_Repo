Create Procedure stage.sp_get_SSRS_Report_Parameters_Burst_SaddleCreek
	(
		@intJobID int,
		@intSSRSReportID int
	)

As
Begin

/*************************************************************************
Purpose : Returns SSRS Report Parameters for Saddle Creek
Inputs :
Returns : None
Created : 21-Jul-2017
History :

*************************************************************************/
	Declare @ResSet Table (
				  ParameterName Varchar(50),
				  ParameterValue Varchar(1000),
				  IsParameterValueSql Bit,
				  IsMultiValued Bit,
				  FileName Varchar(1000))

	Insert Into @ResSet (
		ParameterName,
		ParameterValue,
		IsParameterValueSql,
		IsMultiValued,
		FileName)
	Select Distinct 		
		'ClaimsDivisionNumber' As ParameterName, 	
		C.Field1 As ParameterValue, 	
		P.IsParameterValueSql, 	
		P.IsMultiValued, 	
		Case
			When C.Field1 <> '-1' Then IsNull (C.Field3,Replace (RC.ExportPath,'.xls','_' + Replace (C.Field1,',','_') + '.xls')) 
			Else IsNull (C.Field3,RC.ExportPath)
		End As FileName
	From mapJobSSRSReportParameter p 
	Inner Join mapJobSSRSReportConfig RC 	
	On	RC.mapJobID = P.mapJobID 	
		And	RC.mapSSRSReportID = P.mapSSRSReportID
	Inner Join mapJobDataConfig C
		On	C.mapJobID = P.mapJobID
		And	C.mapJobDataConfigDetailID = P.BurstmapJobDataConfigDetailID
	Where	p.mapJobID = @intJobId
		And p.mapSSRSReportID = @intSSRSReportID
		And Exists (Select * 
				From DataIOGenericFMLA F 
				Where	F.mapJobId = C.mapJobId 
					And F.mapDirectionFlag = 0 
					And F.mapErrorCode Is Null 
					And IsNull (F.mapActionCode,'') <> 'T' 
					And (F.Field4 = C.Field1 or C.Field1 = -1))	


	Update @ResSet
		Set FileName =	  Left (FileName,CharIndex('?',FileName) - 1)
						+ dbo.mapFormatDate (substring (FileName,
									CharIndex('?',FileName) + 1,
									CharIndex('?',FileName,CharIndex('?',FileName)+1) - CharIndex('?',FileName)-1),getdate())
						+ Right (RTrim (FileName), len (RTrim(FileName)) - CharIndex('?',FileName,CharIndex('?',FileName)+1))

	Select
		ParameterName,
		ParameterValue,
		IsParameterValueSql,
		IsMultiValued,
		FileName
	From @ResSet

End
GO

Exec DBA.StageToDBO
Go