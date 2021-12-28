Create Procedure stage.sp_get_SSRS_Report_Parameters_Burst_TysonHourly_232
	(
		@intJobID int,
		@intSSRSReportID int
	)

As
Begin

/*************************************************************************
Purpose : Returns SSRS Report Parameters for Tyson Hourly
Inputs :
Returns : None
Created : 8/14/2019
History :

*************************************************************************/

declare @intSourceJobsID int

select @intSourceJobsID = convert(int,Value)
from mapjobsregistry
where mapjobsid = @intjobID
and keyvalue = 'SourceJobID'

declare @DivisionNumbers table (
DivisionNumber varchar(10)
)

insert into @DivisionNumbers
select distinct Field31
from dataioGeneric_232 Data
where Data.mapjobid = @intSourceJobsID
and Data.mapDirectionFlag = 0 
And Data.mapErrorCode Is Null 
and Data.mapRecordType = 'B'   
and Data.Field69 = 'H'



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
		'strDivisionNumber' As ParameterName, 	
		C.Field1 As ParameterValue, 	
		P.IsParameterValueSql, 	
		P.IsMultiValued, 	
		IsNull (C.Field5,Replace (RC.ExportPath,'.xls','_' + Replace (C.Field2,',','_') + '.xls')) As FileName
	From mapJobSSRSReportParameter p 
	Inner Join mapJobSSRSReportConfig RC 	
	On	RC.mapJobID = P.mapJobID 	
		And	RC.mapSSRSReportID = P.mapSSRSReportID
	Inner Join mapJobDataConfig C
		On	C.mapJobID = P.mapJobID
		And	C.mapJobDataConfigDetailID = P.BurstmapJobDataConfigDetailID
	inner join mapJobsRegistry jr
		on c.mapJobID = jr.mapJobsID
			and jr.KeyValue = 'MultipleDivisionsEmailDistributionList'
	inner join @DivisionNumbers Data
		on Data.DivisionNumber = c.Field1
			and ltrim(rtrim(c.Field4)) != jr.Value
	Where	p.mapJobID = @intJobId
		And p.mapSSRSReportID = @intSSRSReportID

	union

	Select Distinct 		
		'strDivisionNumber' As ParameterName, 	
		'-1' As ParameterValue, 	
		P.IsParameterValueSql, 	
		P.IsMultiValued, 	
		IsNull (C.Field5,Replace (RC.ExportPath,'.xls','_Multiple.xls')) As FileName
	From mapJobSSRSReportParameter p 
	Inner Join mapJobSSRSReportConfig RC 	
	On	RC.mapJobID = P.mapJobID 	
		And	RC.mapSSRSReportID = P.mapSSRSReportID
	Inner Join mapJobDataConfig C
		On	C.mapJobID = P.mapJobID
		And	C.mapJobDataConfigDetailID = P.BurstmapJobDataConfigDetailID
	inner join mapJobsRegistry jr
		on c.mapJobID = jr.mapJobsID
			and jr.KeyValue = 'MultipleDivisionsEmailDistributionList'
	inner join @DivisionNumbers Data
		on Data.DivisionNumber = c.Field1
			and ltrim(rtrim(c.Field4)) = jr.Value
	Where	p.mapJobID = @intJobId
		And p.mapSSRSReportID = @intSSRSReportID


	--Update @ResSet
	--	Set FileName =	  Left (FileName,CharIndex('?',FileName) - 1)
	--					+ dbo.mapFormatDate (substring (FileName,
	--								CharIndex('?',FileName) + 1,
	--								CharIndex('?',FileName,CharIndex('?',FileName)+1) - CharIndex('?',FileName)-1),getdate())
	--					+ Right (RTrim (FileName), len (RTrim(FileName)) - CharIndex('?',FileName,CharIndex('?',FileName)+1))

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