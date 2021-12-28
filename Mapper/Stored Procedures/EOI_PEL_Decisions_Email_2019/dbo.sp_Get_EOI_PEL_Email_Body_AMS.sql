Create Procedure [Stage].[sp_Get_EOI_PEL_Email_Body_AMS]
	(
		@intClientID  as int,    
		@intJobID   as int,    

		@ETSIdentifier Varchar(10),
		@TPolicy Varchar(10),
		@TEmployerName Varchar(8000),
		@TName Varchar(50),
		@EmailContact Varchar(8000),
		@EmailBody varchar(Max) Output,
		@ImageFiles varchar(8000) Output
	)
As
BEGIN TRY    

DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
    
DECLARE @varStoredProc varchar(200)    
DECLARE @varLogMsg  varchar(500)    
    

SET @varStoredProc  = OBJECT_NAME(@@PROCID)   
  

--Declare @intJobID as int			= 6505
--Declare	@TPolicy Varchar(10)		= '00965911'
--Declare	@TName Varchar(50)			= 'AMS_EE_EOI_Initial'
--Declare	@EmailContact Varchar(8000)	= 'THREETESTER@GOOGLY.COM'

--Declare	@EmailBody varchar(Max) 
--Declare	@ImageFiles varchar(8000)


Declare @HTML_Final as  Varchar(Max)  
Declare @HTML_List_Final as Varchar(Max) = ''

/*Place Holder Markers*/
Declare @PH01 as Varchar(100) = (select PlaceHolder01 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @PH02 as Varchar(100) = (select PlaceHolder02 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @PH03 as Varchar(100) = (select PlaceHolder03 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @PH04 as Varchar(100) = (select PlaceHolder04 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @PH05 as Varchar(100) = (select PlaceHolder05 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)

Declare @date2 as date = (Select Distinct DateAdd(day,60,Field15) From DataIOGeneric_1 where mapJobID = @intJobID and Field3 = @TPolicy and Field12 = @EmailContact and Field14 = @ETSIdentifier)
Declare @FinalDate as Varchar(50) = DATENAME(month, @date2) + ' ' + Cast(DATEPART (dd, @date2) as Varchar)  + ', ' +  Cast(DATEPART (yyyy, @date2) as Varchar)

Declare @EName as Varchar(8000) = @TEmployerName

Declare @CoverageType1 as Varchar(8000) = ( 
Select Stuff((SELECT   ',' + Rtrim(Field8) From DataIOGeneric_1 where mapJobID = @intJobID and Field3 = @TPolicy and Field12 = @EmailContact and Field14 = @ETSIdentifier
FOR XML PATH('')) 
, 1, 1, ''))


Declare @CoverageType as Varchar(20) = (
Select 
	Case 
	when @CoverageType1 like '%EE%' and @CoverageType1 like '%SP%' and @CoverageType1 like '%CH%' then 'EE & SP & CH'
	when @CoverageType1 like '%SP%' and @CoverageType1 like '%CH%' then 'SP & CH'
	when @CoverageType1 like '%EE%' and @CoverageType1 like '%CH%' then 'EE & CH'
	when @CoverageType1 like '%EE%' and @CoverageType1 like '%SP%' then 'EE & SP'
	when @CoverageType1 like '%SP%' then 'SP Only'
	When @CoverageType1 like '%CH%' then 'CH Only'
	when @CoverageType1 like '%EE%' then 'EE Only'
	else '' End
)

Declare @Question as Varchar(200) = (
Select 
	Case 
	when @CoverageType1 like '%EE%' and @CoverageType1 like '%SP%' and @CoverageType1 like '%CH%' then 'questions about you, your spouse and your children'
	when @CoverageType1 like '%SP%' and @CoverageType1 like '%CH%' then 'questions about your spouse and children'
	when @CoverageType1 like '%EE%' and @CoverageType1 like '%CH%' then 'questions about you and your children'
	when @CoverageType1 like '%EE%' and @CoverageType1 like '%SP%' then 'questions about you and your spouse'
	when @CoverageType1 like '%SP%' then 'questions about your spouse'
	When @CoverageType1 like '%CH%' then 'questions about your children'
	when @CoverageType1 like '%EE%' then 'questions'
	else 'questions' End
)

Declare @C_RSN_EOI  as Varchar(20)  = (
Select Field13 From DataIOGeneric_1 where mapJobID = @intJobID and Field3 = @TPolicy and Field12 = @EmailContact and Field14 = @ETSIdentifier
Group by Field13
)

Declare @WhyAnswer as Varchar(1000) = (Select Case 
											When @C_RSN_EOI = '01' then 'You need to provide a Statement of Health because you&#39;re requesting a dollar amount of coverage that requires health information for approval.'  
											When @C_RSN_EOI = '04' then 'You need to provide a Statement of Health because you&#39;re requesting a dollar amount of coverage that requires health information for approval'
											else 'You need to provide a Statement of Health because you&#39;re applying outside of the normal enrollment period.' end)

declare @date as date = getdate()
Declare @DocMonth as Varchar(2) = (Select Right ('00' + Cast(DATEPART (mm, @date) as Varchar),2))
Declare @DocYear as Varchar(2) = (Select Right (Cast(DATEPART (yyyy, @date) as Varchar),2))


Declare @C_SRC_SUB  as Varchar(20)  = (
Select Field17 From DataIOGeneric_1 where mapJobID = @intJobID and Field3 = @TPolicy and Field12 = @EmailContact and Field14 = @ETSIdentifier
Group by Field17
)

Declare @NeedHelp as Varchar(1000) = (Select 
										Case 
										When @C_SRC_SUB = '8'	
										then ' 1-866-220-8460 </br> 8 a.m to 6 p.m. ET, Monday &ndash; Friday'
										else ' 1-800-421-0344 </br> 8 a.m to 8 p.m. ET, Monday &ndash; Friday'
										end)

Declare @NeedHelpEmail as Varchar(1000) = (Select 
										Case 
										When @C_SRC_SUB = '8'	
										then 'amsteam@unum.com'
										else 'askunum@unum.com'
										end)

/*initilize HTML*/
Set @HTML_Final = (Select TemplateHTML from [EmailTemplatesPEL] where TemplateName = @TName)

/*Replace Place Holders*/
if (isnull(@PH01,'') <> '') Select @HTML_Final = Replace(@HTML_Final,@PH01,@EName) 
if (isnull(@PH02,'') <> '') Select @HTML_Final = Replace(@HTML_Final,@PH02,@TPolicy)
if (isnull(@PH03,'') <> '') Select @HTML_Final = Replace(@HTML_Final,@PH03,@FinalDate)
if (isnull(@PH04,'') <> '') Select @HTML_Final = Replace(@HTML_Final,@PH04,@Question)
if (isnull(@PH05,'') <> '') Select @HTML_Final = Replace(@HTML_Final,@PH05,@WhyAnswer)

Select @HTML_Final = Replace(@HTML_Final,'[Month]',@DocMonth)
Select @HTML_Final = Replace(@HTML_Final,'[Year]',@DocYear)
Select @HTML_Final = Replace(@HTML_Final,'<!––ContactNumber1––>',@NeedHelp)
Select @HTML_Final = Replace(@HTML_Final,'<!––ContactEmail01––>',@NeedHelpEmail)

/*Place Holder Markers*/
Declare @LPH01 as Varchar(100) = (select List_PlaceHolder01 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @LPH02 as Varchar(100) = (select List_PlaceHolder02 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @LPH03 as Varchar(100) = (select List_PlaceHolder03 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @LPH04 as Varchar(100) = (select List_PlaceHolder04 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)
Declare @LPH05 as Varchar(100) = (select List_PlaceHolder05 from dbo.[EmailTemplatesPEL] where TemplateName = @TName)

Declare @HTML_List_Basic as Varchar(8000) = isnull((Select List_Text + char(13) + char(10) from [EmailTemplatesPEL] where TemplateName = @TName),'')

create table #TmpList
(
RowNum int,
StakeholderID Varchar(20),	
EE_Name Varchar(500),
RelationshipType Varchar(10), 
beneft  Varchar(200),
PolicyDiv Varchar(50)
)

if @TName =  'AMS_PA_EOI_FYI_List'
Begin 
	Insert into #TmpList
	Select 
	row_number() OVER (ORDER BY Field7,KeyField3) as RowNum,
	KeyField1,	Field7,	Field8,	Field9,	Field10 
	From DataIOGeneric_1
	Where 
		mapJobID = @intJobID and
		Field3 = @TPolicy and
		Field6 = @TEmployerName and 

		(mapRecordType in ('EE') 
		or mapRecordType in ('PA') and len(Rtrim(isnull(Field11,''))) > 0)

		and Field11 Like @EmailContact
		and mapErrorCode is null 
		and mapActioncode in ('N','C')
		and isnull(Field60,'') <> '' 
		and Field61 is null
		and Field62 is null
End 

if @TName =  'AMS_PA_EOI_Action_Required_List'
Begin 
	Insert into #TmpList
	Select 
	row_number() OVER (ORDER BY Field7,KeyField3) as RowNum,
	KeyField1,	Field7,	Field8,	Field9,	Field10 
	From DataIOGeneric_1
	Where 
		mapJobID = @intJobID and
		Field3 = @TPolicy and
		Field6 = @TEmployerName and
		mapRecordType = 'PA' and 
		isnull(Field11,'') Like isnull(@EmailContact,'')
		and mapErrorCode is null 
		and mapActioncode in ('N','C')
		and isnull(Field60,'') <> '' 
		and Field61 is null
		and Field62 is null
End 

if @TName in( 'AMS_EE_EOI_Initial', 'AMS_EE_EOI_Reminder','AMS_EE_EOI_Final_Notice')
Begin 
	Insert into #TmpList
	Select Distinct
	row_number() OVER (ORDER BY Field9) as RowNum,
	Null,	Null,	Null,	Field9,	Null 
	From DataIOGeneric_1
	Where 
		mapJobID = @intJobID and
		Field3 = @TPolicy and
		Field6 = @TEmployerName and
		mapRecordType = 'EE' and 
		Field12 Like @EmailContact and
		Field14 = @ETSIdentifier
		and mapErrorCode is null 
		and mapActioncode in ('N','C')
	Group by Field9
End 

Declare @MaxRowNUMBER as int = isnull((Select Max(RowNum) from #TmpList),0)
Declare @CurRowNUMBER as int = 1

/*List Type 1 */
Declare @BenefitName as Varchar(100) = ''

/*List Type 2 */
Declare @EEName as Varchar(100) = ''
Declare @Who as Varchar(100) = ''
Declare @Benefit as Varchar(100) = ''
Declare @Division as Varchar(100) = ''

-- Select * from #TmpList
while @CurRowNUMBER <=  @MaxRowNUMBER
Begin

	if @TName in ('AMS_PA_EOI_FYI_List', 'AMS_PA_EOI_Action_Required_List')
	Begin 
		Set @BenefitName	= ''
		Set @EEName			= (Select EE_Name FRom #TmpList where RowNum = @CurRowNUMBER)
		Set @Who			= (Select Case when RelationshipType = 'EE' then 'Employee' when RelationshipType = 'SP' then 'Spouse' when RelationshipType = 'CH' then 'Child' end From #TmpList where RowNum = @CurRowNUMBER)
		Set @Benefit		= (Select beneft FRom #TmpList where RowNum = @CurRowNUMBER)
		Set @Division		= (Select PolicyDiv FRom #TmpList where RowNum = @CurRowNUMBER)
	End 
	Else 
		Set @BenefitName	= (Select beneft FRom #TmpList where RowNum = @CurRowNUMBER)
	
	if (isnull(@LPH01,'') <> '') Set @HTML_List_Final = @HTML_List_Final + (Select Replace(@HTML_List_Basic, @LPH01, @BenefitName))
	else
	Begin 
		Set @HTML_List_Final = @HTML_List_Final + (Select Replace(@HTML_List_Basic, isnull(@LPH02,''), isnull(@EEName,'')))
		Set @HTML_List_Final = (Select Replace(@HTML_List_Final, isnull(@LPH03,''), isnull(@Who,'')))
		Set @HTML_List_Final = (Select Replace(@HTML_List_Final, isnull(@LPH04,''), isnull(@Benefit,'')))
		Set @HTML_List_Final = (Select Replace(@HTML_List_Final, isnull(@LPH05,''), isnull(@Division,'')))
	End 

	--Select @HTML_List_Final, @BenefitName, @EEName, @Who, @Benefit, @Division

	Set @CurRowNUMBER = @CurRowNUMBER + 1
end 

Select @HTML_Final = Replace(@HTML_Final, '[List_PlaceHolder]', @HTML_List_Final)

Set @EmailBody = (Select @HTML_Final as EmailBody)
set @ImageFiles = (Select ImageFiles from dbo.[EmailTemplatesPEL] where TemplateName = @TName)

Drop Table #TmpList

--SET  @varLogMsg = 'Get EOI PEL Email Body: ' + '(' + Cast(@intJobID as varchar) + ','  + isnull(@ETSIdentifier,'') + ','  + isnull(@TPolicy,'') + ','  + isnull(@TName,'')  + ','  + isnull(@EmailContact,'') + ')'
--EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    


END TRY    

  
/*************************************************************************    
*************************************************************************/  
BEGIN CATCH    
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)   
    
 -- Store the Error Message in the var    
 SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)    
  		-- + '(' + Cast(@intJobID as varchar) + ','  + @ETSIdentifier + ','  + @TPolicy + ','  + @TName  + ','  + @EmailContact + ')'
		+ '(' + Cast(@intJobID as varchar) + ','  + isnull(@ETSIdentifier,'') + ','  + isnull(@TPolicy,'') + ','  + isnull(@TName,'')  + ','  + isnull(@EmailContact,'') + ')'
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
 /*************************************************************************    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, 'Error', @varMessage, 0 ,0    
    
 RAISERROR(@varMessage, 16, 1)    
END CATCH
GO
DBA.StageTODBO
GO