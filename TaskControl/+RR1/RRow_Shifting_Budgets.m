classdef RRow_Shifting_Budgets < RR1.RRow
   
    properties
        initial_budget
        second_budget
        step_switch
        budget_switched
    end

    methods
        function self = RRow_Shifting_Budgets(subject, initial_budget, varargin);
            % assert(ischar(initial_budget) && ismember(initial_budget, {'hi', 'lo'}), ...
            %     'pass "hi" or "lo" for initial budget');
            self@RR1.RRow(subject, varargin{:});
            self.initial_budget = initial_budget;
            
            InitializeBudget(self);
            fprintf('\n\nInitialBudget = %d \n\t second budget = %d\n', ...
                self.initial_budget, self.second_budget);
        end

        function InitializeTask(self)
            self.taskName = 'RRow_Shifting_Budgets';
            InitializeTask@RR1.RRow(self);
            
        end

        function InitializeBudget(self)
            self.solar_arc_steps_taken = 0;

            if self.initial_budget == self.maxTime
                self.step_switch = nan;
                self.second_budget = self.initial_budget;
            else
                self.solar_arc_step_time = self.initial_budget / self.solar_arc_n_steps;
                switchTime = self.maxTime / 2;
                self.step_switch = ceil(switchTime / self.solar_arc_step_time);
                remainingSteps = self.solar_arc_n_steps - self.step_switch;
                remainingTime = self.maxTime - (self.solar_arc_step_time * self.step_switch);
                steptime2 = remainingTime / remainingSteps;
                self.second_budget = steptime2 * self.solar_arc_n_steps;
            end

        end

        function RunTask(self)
            self.solar_arc_step_time = self.initial_budget / self.solar_arc_n_steps;
            self.budget_switched = false;
            RunTask@RR1.RRow(self);
        end

        function Check_and_Step_Solar_arc(self)
            if self.solar_arc_steps_taken == self.step_switch && ~self.budget_switched
                self.solar_arc_step_time = self.second_budget / self.solar_arc_n_steps;
                self.budget_switched = true;
                self.WriteMsg('Budget change!');
            end

            Check_and_Step_Solar_arc@RR1.RRow(self);
            
        end




    end

end
