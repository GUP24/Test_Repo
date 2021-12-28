if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_InsertReportDefaultValueForEmployer]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_InsertReportDefaultValueForEmployer]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO


CREATE TRIGGER trg_InsertReportDefaultValueForEmployer ON [dbo].[ReportsDescriptions] 
FOR INSERT
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

-- This trigger is just for temporary purpose, once config fixes this issue, this will be removed

Declare @EmpID int, @RptID int, @GrpEmpID int, @RptParamsID int, @RptFileName varchar(50), @ReportName varchar(100)

Select @RptID = ReportsID, @EmpID = EmployersID, @GrpEmpID = GroupEmployerId from inserted 
select @ReportName = ReportName, @RptFileName = ReportFileName from Reports where ReportsID = @RptID

If ltrim(rtrim(@RptFileName)) = 'DemographicChange.rpt'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 9
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'0',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '0', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'ChangedTransactions.rpt'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 2
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'0',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '0', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'BeneficiaryAllocationReport.rpt' AND @ReportName not like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'1',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '1', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'BeneficiaryAllocationReport.rpt' AND @ReportName like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'2',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '2', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'NotEnrolledReport.rpt'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'1',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '1', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'NextYearNotEnrolledReport.rpt' 
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'2',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '2', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'OptOutReport.rpt' AND @ReportName not like '% next year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'1',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '1', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'OptOutReport.rpt' AND @ReportName like '% next year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'2',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '2', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'ConfirmationStatement.rpt' AND @ReportName not like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'1',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '1', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'ConfirmationStatement.rpt' AND @ReportName like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'2',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '2', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'MissingBeneficiaryReport.rpt' AND @ReportName not like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'1',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '1', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'MissingBeneficiaryReport.rpt' AND @ReportName like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'2',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '2', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'PremiumReport.rpt' AND @ReportName not like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'1',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '1', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

Else If ltrim(rtrim(@RptFileName)) = 'PremiumReport.rpt' AND @ReportName like 'Next Year %'
	begin
	Select @RptParamsID = ReportParameterID from ReportsParameters Where ReportsID = @RptID And eeParametersID = 10
	If not exists(select * from ReportsEmpDefaultValue where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID)
		begin
		Insert into ReportsEmpDefaultValue(ReportParameterID, GroupEmployerID, EmployersID, DefaultValue, AuditLogonID)
			Values(@RptParamsID, @GrpEmpID, @EmpID,'2',-71)
		end
	else 
		begin
		update ReportsEmpDefaultValue set DefaultValue = '2', AuditLogonID = -71 Where ReportParameterID = @RptParamsID and GroupEmployerID = @GrpEmpID and EmployersID=@EmpID 
		end
	end

END



GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

