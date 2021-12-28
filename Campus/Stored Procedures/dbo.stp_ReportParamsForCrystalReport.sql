IF EXISTS (SELECT  * FROM sysobjects WHERE ID = object_id(N'[dbo].[stp_ReportParamsForCrystalReport]') AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_ReportParamsForCrystalReport]
GO


SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO


/******************************************************************************************
PROCEDURE NAME:	stp_ReportParamsForCrystalReport
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
03/18/2003	Tamara		get default Value from new table "ReportsEmpDefaultValue"
03/25/1003	sdarisipudi	Logic Changed
********************************************************************************************/

CREATE PROCEDURE [dbo].[stp_ReportParamsForCrystalReport]
(
	@intReportsID		INT,
	@intEmployersID		INT,
	@intGroupEmployerID 	INT
)
WITH ENCRYPTION
AS

SELECT	RP.*, 
	eeParams.eeFieldTypeID, 
	eeParams.ListTypeFlag, 
	eeParams.DependsOn, 
	eeParams.DependsOn1, 
	eeParams.DependsOn2, 
	eeParams.MaximumLength, 
	ReportsEmpDefaultValue.DefaultValue 

FROM 	ReportsParameters RP 
	INNER JOIN eeParameters eeParams ON RP.eeParametersID = eeParams.eeParametersID 
	LEFT OUTER JOIN ReportsEmpDefaultValue ON RP.ReportParameterID = ReportsEmpDefaultValue.ReportParameterID 
	AND ReportsEmpDefaultValue.EmployersID = @intEmployersID AND ReportsEmpDefaultValue.GroupEmployerID = @intGroupEmployerID 

WHERE  	RP.ReportsID = @intReportsID 
	AND RP.UsedInReportFlag = 1 

ORDER BY RP.ParameterProcessOrder


/*
Declare @intReportParameterId      int,
	@inteeParametersID         int,
	@sParameterName            varchar(50),
	@sDefaultValue             varchar(100),
	@tinyParameterHiddenFlag   tinyint,
	@tinyParameterDisplayOrder tinyint,
	@tinyParameterProcessOrder tinyint,
	@intUsedInReportFlag       int,
	@inteeFieldTypeID          int,
	@tinyListTypeFlag          tinyint,
	@intDependsOn 		   int,
	@intDependsOn1             int,
	@intDependsOn2             int, 
	@tinyMaximumLength         tinyint
	
Create  Table #Table (ReportsID int, ReportParameterId int, eeParametersID int,  ParameterName varchar(50), DefaultValue varchar(100),
			ParameterHiddenFlag  tinyint, ParameterDisplayOrder tinyint, ParameterProcessOrder tinyint, 
			UsedInReportFlag int,  eeFieldTypeID int,
			ListTypeFlag tinyint, DependsOn int, DependsOn1 int, DependsOn2 int, MaximumLength tinyint)

Declare cReport cursor for
	Select ReportParameterId from  ReportsParameters where ReportsId = @intReportsID
				
Open cReport
Fetch next from cReport into @intReportParameterId
While @@Fetch_Status = 0
	Begin
		set @sDefaultValue = ''
		Select @sDefaultValue = DefaultValue from ReportsEmpDefaultValue where ReportParameterID = @intReportParameterId
			and EmployersID = @intEmployersID and GroupEmployerID = @intGroupEmployerID
		if @sDefaultValue is Null 
			set @sDefaultValue = ''
		
		Select	@intReportParameterId = RP.ReportParameterId,
			@inteeParametersID =  RP.eeParametersID,
			@sParameterName  = RP.ParameterName,
			@tinyParameterHiddenFlag = ParameterHiddenFlag,
			@tinyParameterDisplayOrder = ParameterDisplayOrder,
			@tinyParameterProcessOrder = ParameterProcessOrder,
			@intUsedInReportFlag = UsedInReportFlag,
			@inteeFieldTypeID = eeFieldTypeID,
			@tinyListTypeFlag = ListTypeFlag,
			@intDependsOn = DependsOn,
			@intDependsOn1 = DependsOn,
			@intDependsOn2 = DependsOn,
			@tinyMaximumLength = MaximumLength

		From 	ReportsParameters RP
		Inner Join eeParameters eeParams On RP.eeParametersID = eeParams.eeParametersID
		Where 	RP.ReportsID = @intReportsID
			and ReportParameterID = @intReportParameterId
			and RP.UsedInReportFlag = 1 
			ORDER BY RP.ParameterDisplayOrder
	Insert into #Table Values(@intReportsID, @intReportParameterId, @inteeParametersID, @sParameterName, @sDefaultValue, 
				  @tinyParameterHiddenFlag, @tinyParameterDisplayOrder, @tinyParameterProcessOrder,
				  @intUsedInReportFlag, @inteeFieldTypeID,
				  @tinyListTypeFlag, @intDependsOn, @intDependsOn1, @intDependsOn2, @tinyMaximumLength)
	Fetch next from cReport into @intReportParameterId
	End
	Close cReport
	Deallocate cReport

Select * from  #Table
Drop table   #Table 
*/



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


GRANT  EXECUTE  ON [dbo].[stp_ReportParamsForCrystalReport]  TO [eeCampus]
GO