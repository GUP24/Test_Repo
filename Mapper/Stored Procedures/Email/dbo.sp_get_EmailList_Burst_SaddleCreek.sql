Create Procedure stage.sp_get_EmailList_Burst_SaddleCreek
	(
		@intJobID int
	)

As
Begin

/*************************************************************************
Purpose : Returns list of files and Email to addresses for Saddle Creek Burst report
Inputs :
Returns : None
Created : 21-Jul-2017
History :

*************************************************************************/

Declare @ResSet Table (
				  FilePath Varchar(1000),
				  FileName Varchar(1000),
				  EmailTo VarChar (1000),
				  FileCompression Int,
				  EmailTypeID Int,
				  EmailBcc VarChar (1000),
				  EmailSubject VarChar (1000))

	Declare @ResSetGroup Table (
				  FileName Varchar(max))

	Declare @ResSetGroupSubject Table (
				  Subject Varchar(max))

	Insert Into @ResSet
	Select Distinct
		RC.ExportPathPrefix,
		Case
			When C.Field1 <> '-1' Then IsNull (C.Field3,Replace (RC.ExportPath,'.xls','_' + Replace (C.Field1,',','_') + '.xls'))
			Else IsNull (C.Field3,RC.ExportPath)
		End,
		C.Field2,
		IsNull (RC.mapJobFileCompressionID,0),
		13,
		'',
		C.Field1
	From mapJobSSRSReportConfig RC
	Inner Join mapJobSSRSReportParameter RP
		On	RP.mapJobId = RC.mapJobId
		And	RP.mapSSRSReportId = RC.mapSSRSReportId
	Inner Join mapJobDataConfig C
		On C.mapJobId = RC.mapJobId
		And C.mapJobDataConfigDetailId = RP.BurstmapJobDataConfigDetailId
		And C.ActiveConfiguration = 1
	Where RC.mapjobid = @intJobID
		And Exists (Select * 
				From DataIOGenericFMLA F 
				Where	F.mapJobId = C.mapJobId 
					And F.mapDirectionFlag = 0 
					And F.mapErrorCode Is Null 
					And IsNull (F.mapActionCode,'') <> 'T' 
					And (F.Field4 = C.Field1 or C.Field1 = -1))	

		Update @ResSet
		Set FileName =	  RTrim (FilePath) + Case When Right (RTrim (FilePath),1) Not In ('\','/') Then '\' Else '' End + 
						+ Left (FileName,CharIndex('?',FileName) - 1)
						+ dbo.mapFormatDate (substring (FileName,
									CharIndex('?',FileName) + 1,
									CharIndex('?',FileName,CharIndex('?',FileName)+1) - CharIndex('?',FileName)-1),getdate())
						+ Right (RTrim (FileName), len (RTrim(FileName)) - CharIndex('?',FileName,CharIndex('?',FileName)+1))

	Insert Into @ResSetGroup
	Select Distinct FileName
	From @ResSet

	Insert Into @ResSetGroupSubject
	Select Distinct EMailSubject
	From @ResSet
--	Where EMailSubject <> -1

	Select Distinct
		EmailTo,
		Stuff ((Select (',' + FileName)                                                                  
		From @ResSet R2
		Where R.EmailTo = R2.EmailTo
		For XML Path('')) ,1,1,'') As FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		IsNull (Stuff ((Select (',' + EmailSubject)
		From @ResSet R2
		Where R.EmailTo = R2.EmailTo
			and EMailSubject <> -1
		Order By Cast (EmailSubject As Int)
		For XML Path('')) ,1,1,''),'') As EmailSubject,
		'' As EmailBody
	From @ResSet R
	Where R.FileName Is Not Null

	Union
	
	Select Distinct
		EmailTo,
		Stuff ((Select (',' + FileName)                                                                  
		From @ResSetGroup R2
		For XML Path('')) ,1,1,''),
		FileCompression,
		EmailTypeID,
		EmailBcc,
		Stuff ((Select (',' + R2.Subject)                                                                  
		From @ResSetGroupSubject R2
		Order By Cast (R2.Subject As Int)
		For XML Path('')) ,1,1,''),
		''
	From @ResSet R
	Where R.FileName Is Null
	Order By EmailTo

End
GO

Exec DBA.StageToDBO
Go
