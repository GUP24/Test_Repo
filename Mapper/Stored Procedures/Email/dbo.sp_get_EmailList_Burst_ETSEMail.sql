Create Procedure stage.sp_get_EmailList_Burst_ETSEMail
	(
		@intJobID int
	)

As
Begin

/*************************************************************************
Purpose : Returns list of files and Email to addresses for ETS Email Burst report
Inputs :
Returns : None
Created : 29-Sep-2017
History :

*************************************************************************/
	Declare @intEmailBody Int
	Declare @tableStart VarChar(100) = '<table style=''width:296.75pt;margin-left:5.65pt;border-collapse:collapse''>'
	Declare @RowStart VarChar (10) = '<tr>'
	Declare @HeaderCellStart VarChar (200) = '<td style=''border:solid windowtext 1.0pt''><p align=center style=''text-align:center''><b><span style=''font-family:"Verdana",sans-serif''>'
	Declare @HeaderCellEnd VarChar (50) = '</span></b></p></td>'
	Declare @CellStart VarChar (200) = '<td style=''border:solid windowtext 1.0pt''><p><span style=''font-family:"Verdana",sans-serif; color:black''>'
	Declare @CellEnd VarChar (20) = '</span></p></td>'
	Declare @RowEnd VarChar (10) = '</tr>'
	Declare @tableEnd VarChar(10) = '</table>'

	Select @intEmailBody = EmailBodyId
	From mapJobsEmailBodySubjectToMappings
	Where mapjobsid = @intJobID

	Declare @ResSet Table (	EmailTo VarChar (1000),
							FileName Varchar(1000),
							FileCompression Int,
							EmailTypeID Int,
							EmailBcc VarChar (1000),
							EmailSubject VarChar (1000),
							EmailBody VarChar (max),
							Idx VarChar (100))

	Insert Into @ResSet (
		EmailTo,
		FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody,
		Idx)
	Select Distinct
		Case When IsNull (D.Field8,'') Not Like '%@%' Then 'UnumEofI@unum.com' Else RTrim (D.Field8) End As EmailTo,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + D.Field5 + '_' + D.Field16 + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		'UnumEofI@unum.com' As EmailBcc,
		Case When IsNull (D.Field8,'') Not Like '%@%' Then 'NEED TO IDENTIFY PLAN ADMIN  ---  ' Else '' End As EmailSubject,
		Replace (Replace (B.Content,'«Plan Admin Contact»',D.Field7),'«Policy»', D.Field5) As EmailBody,
		D.Field5 + '_' + D.Field16 As Idx
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGeneric_1 D
		On	mapJobID = MFC.mapJobsID
		And mapActionCode In ('N','C')
		And mapErrorCode Is Null
	Inner Join mapJobsEmailBody B
		On B.EmailBodyId = @intEmailBody
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null

	Select
		D.Field5 + '_' + D.Field16 As Idx,
		  @CellStart + RTrim (Field1) + @CellEnd
		+ @CellStart + RTrim (Field2) + @CellEnd
		+ @CellStart + RTrim (Field3) + @CellEnd
		+ @CellStart + RTrim (Field4) + @CellEnd
		+ @CellStart + RTrim (Field6)  + @CellEnd As Field1,
		0 As DepCount
	Into #DetailRows
	From DataIOGeneric_1 D
	Where	mapJobID = @intJobID
		And mapActionCode In ('N','C')
		And mapErrorCode Is Null

	Update T
		Set DepCount = RCount
	From #DetailRows T
	Inner Join (Select
					D.Field5 + '_' + D.Field16 As Idx, 
					Count (*) As RCount
				From DataIOGeneric_1 D
				Where	mapJobID = @intJobID
					And mapActionCode In ('N','C')
					And mapErrorCode Is Null
				Group By D.Field5 + '_' + D.Field16) T2
	On T.Idx = T2.Idx

	Select
		D.Field5 + '_' + D.Field16 As Idx,
		  @tableStart
		+ @RowStart 
		+ @HeaderCellStart
		+ 'LAST NAME'
		+ @HeaderCellEnd
		+ @HeaderCellStart
		+ 'FIRST NAME'
		+ @HeaderCellEnd
		+ @HeaderCellStart
		+ 'Relation Type Requiring EOI'
		+ @HeaderCellEnd
		+ @HeaderCellStart
		+ 'Benefit requiring EOI'
		+ @HeaderCellEnd
		+ @HeaderCellStart
		+ 'Division'
		+ @HeaderCellEnd
		+ @RowEnd
		+ '&'
		+ Stuff ((Select 
					  @RowStart
					+ Field1
					+ @RowEnd
				  From #DetailRows R2
				  Where D.Field5 + '_' + D.Field16 = R2.Idx
						And DepCount <=14
				  Order By Idx For XML Path('')) ,1,1,'')
		+ @tableEnd As BodyTable
	Into #DetailRowsGroup
	From DataIOGeneric_1 D
	Where	mapJobID = @intJobID
		And mapActionCode In ('N','C')
		And mapErrorCode Is Null
	Group By D.Field5 + '_' + D.Field16
	Order By D.Field5 + '_' + D.Field16

	Update #DetailRowsGroup
		Set BodyTable = Replace (Replace (BodyTable,'&lt;','<'),'&gt;','>')

	Update Res
		Set Res.EmailBody = Replace (Res.EmailBody,'«table»',IsNull (D.BodyTable,'')),
			Res.FileName = Case When D.BodyTable Is Null Then Res.FileName Else '' End
	From @ResSet Res
	Left Join #DetailRowsGroup D
		On D.Idx = Res.Idx


	Drop Table 	#DetailRows
	Drop Table 	#DetailRowsGroup

	Select
		EmailTo,
		FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody
	From @ResSet Res

End
GO

Exec DBA.StageToDBO
Go